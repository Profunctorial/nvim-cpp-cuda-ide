#!/usr/bin/env python3
"""
Lightweight, zero-dependency DAP adapter for NVIDIA cuda-gdb (via GDB/MI2).

Why this exists:
  Microsoft's cpptools OpenDebugAD7 bridge is CPU-only: it appends `--thread 1`
  to stack/variable/step commands (which breaks GPU kernel stepping with error
  0x80004004 and hides GPU variables), and it crashes on `set cuda break_on_launch`
  because cuda-gdb omits `bkptno` on automatic kernel-entry stops.

  This adapter speaks GDB/MI2 directly to `cuda-gdb` while respecting active
  CUDA GPU focus (kernel / grid / block / thread / warp / lane), supporting:
    - Host C++ and GPU CUDA kernel breakpoints, conditional breakpoints, logpoints
    - `set cuda break_on_launch application`
    - Stepping (next / stepIn / stepOut / continue / run_to_cursor / restart)
    - GPU + host stack frames, locals, watches, hover evaluation, CUDA Focus scope
    - Live CUDA focus switching (`cuda block ... thread ...`) with automatic UI refresh
    - Attach to PID (e.g., Python / PyTorch / vLLM processes)
"""

from __future__ import annotations

import concurrent.futures
import json
import os
import re
import signal
import subprocess
import sys
import threading
from typing import Any


# =============================================================================
# GDB/MI2 Output Parser
# =============================================================================
class MIParser:
    def __init__(self, text: str) -> None:
        self.text = text
        self.pos = 0
        self.n = len(text)

    def _peek(self) -> str:
        return self.text[self.pos] if self.pos < self.n else ""

    def parse_c_string(self) -> str:
        if self._peek() != '"':
            return ""
        self.pos += 1
        out: list[str] = []
        while self.pos < self.n:
            ch = self.text[self.pos]
            self.pos += 1
            if ch == '"':
                break
            if ch == "\\" and self.pos < self.n:
                esc = self.text[self.pos]
                self.pos += 1
                if esc == "n":
                    out.append("\n")
                elif esc == "t":
                    out.append("\t")
                elif esc == "r":
                    out.append("\r")
                elif esc == '"':
                    out.append('"')
                elif esc == "\\":
                    out.append("\\")
                elif esc in "01234567":
                    octal = esc
                    for _ in range(2):
                        if self.pos < self.n and self.text[self.pos] in "01234567":
                            octal += self.text[self.pos]
                            self.pos += 1
                        else:
                            break
                    out.append(chr(int(octal, 8)))
                else:
                    out.append(esc)
            else:
                out.append(ch)
        return "".join(out)

    def parse_value(self) -> Any:
        ch = self._peek()
        if ch == '"':
            return self.parse_c_string()
        if ch == "{":
            return self.parse_tuple()
        if ch == "[":
            return self.parse_list()
        # Fallback bare token
        start = self.pos
        while self.pos < self.n and self.text[self.pos] not in ",}]":
            self.pos += 1
        return self.text[start : self.pos]

    def parse_result(self) -> tuple[str, Any]:
        start = self.pos
        while self.pos < self.n and self.text[self.pos] not in "=,}]":
            self.pos += 1
        key = self.text[start : self.pos]
        if self._peek() == "=":
            self.pos += 1
            val = self.parse_value()
            return key, val
        return key, ""

    def parse_tuple(self) -> dict[str, Any]:
        res: dict[str, Any] = {}
        if self._peek() == "{":
            self.pos += 1
        while self.pos < self.n and self._peek() != "}":
            if self._peek() == ",":
                self.pos += 1
                continue
            k, v = self.parse_result()
            if k in res:
                if not isinstance(res[k], list):
                    res[k] = [res[k]]
                res[k].append(v)
            else:
                res[k] = v
        if self._peek() == "}":
            self.pos += 1
        return res

    def parse_list(self) -> list[Any]:
        items: list[Any] = []
        if self._peek() == "[":
            self.pos += 1
        while self.pos < self.n and self._peek() != "]":
            if self._peek() == ",":
                self.pos += 1
                continue
            ch = self._peek()
            if ch in '"{[':
                items.append(self.parse_value())
            else:
                k, v = self.parse_result()
                items.append({k: v})
        if self._peek() == "]":
            self.pos += 1
        return items

    def parse_results_dict(self) -> dict[str, Any]:
        res: dict[str, Any] = {}
        while self.pos < self.n:
            if self._peek() == ",":
                self.pos += 1
                continue
            k, v = self.parse_result()
            if not k:
                break
            if k in res:
                if not isinstance(res[k], list):
                    res[k] = [res[k]]
                res[k].append(v)
            else:
                res[k] = v
        return res


def mi_quote(s: str) -> str:
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


# =============================================================================
# CUDA-GDB DAP Adapter
# =============================================================================
class CudaGdbDapAdapter:
    def __init__(self) -> None:
        self.seq = 1
        self.write_lock = threading.Lock()
        self.mi_token = 1
        self.mi_lock = threading.Lock()
        self.pending: dict[int, concurrent.futures.Future[tuple[str, dict[str, Any]]]] = {}

        self.proc: subprocess.Popen[bytes] | None = None
        self.reader_thread: threading.Thread | None = None

        self.launch_config: dict[str, Any] = {}
        self.is_attach = False
        self.terminated = False

        self.cuda_focus: dict[str, Any] | None = None
        self.last_stop_frame: dict[str, Any] | None = None
        self.breakpoints_by_file: dict[str, list[str]] = {}
        self.frame_map: dict[int, int] = {}  # dap frameId -> gdb frame level
        self.var_ref_counter = 1000
        self.var_refs: dict[int, dict[str, Any]] = {}

        self.capture_lock = threading.Lock()
        self.console_capture: list[str] | None = None

    # -------------------------------------------------------------------------
    # DAP Framing
    # -------------------------------------------------------------------------
    def _send_dap(self, msg: dict[str, Any]) -> None:
        with self.write_lock:
            msg["seq"] = self.seq
            self.seq += 1
            raw = json.dumps(msg).encode("utf-8")
            header = f"Content-Length: {len(raw)}\r\n\r\n".encode("ascii")
            try:
                sys.stdout.buffer.write(header + raw)
                sys.stdout.buffer.flush()
            except BrokenPipeError:
                pass

    def send_response(
        self, req: dict[str, Any], body: dict[str, Any] | None = None, success: bool = True, message: str | None = None
    ) -> None:
        resp: dict[str, Any] = {
            "type": "response",
            "request_seq": req["seq"],
            "command": req["command"],
            "success": success,
        }
        if body is not None:
            resp["body"] = body
        if message is not None:
            resp["message"] = message
        self._send_dap(resp)

    def send_event(self, event: str, body: dict[str, Any] | None = None) -> None:
        ev: dict[str, Any] = {"type": "event", "event": event}
        if body is not None:
            ev["body"] = body
        self._send_dap(ev)

    def send_output(self, text: str, category: str = "console") -> None:
        if text:
            self.send_event("output", {"category": category, "output": text})

    def _read_dap(self) -> dict[str, Any] | None:
        headers: dict[str, str] = {}
        while True:
            line = sys.stdin.buffer.readline()
            if not line:
                return None
            if line in (b"\r\n", b"\n"):
                break
            decoded = line.decode("ascii", errors="replace").strip()
            if ":" in decoded:
                k, v = decoded.split(":", 1)
                headers[k.strip().lower()] = v.strip()
        length = int(headers.get("content-length", "0"))
        if length <= 0:
            return None
        body = sys.stdin.buffer.read(length)
        if not body:
            return None
        return json.loads(body.decode("utf-8"))

    # -------------------------------------------------------------------------
    # GDB/MI2 Subprocess & I/O
    # -------------------------------------------------------------------------
    def _start_gdb(self, gdb_path: str, cwd: str | None) -> None:
        if self.proc is not None:
            return
        cmd = [gdb_path, "--interpreter=mi2", "-q"]
        self.proc = subprocess.Popen(
            cmd,
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            cwd=cwd if (cwd and os.path.isdir(cwd)) else None,
            bufsize=0,
        )
        self.reader_thread = threading.Thread(target=self._mi_reader_loop, daemon=True)
        self.reader_thread.start()
        threading.Thread(target=self._stderr_reader_loop, daemon=True).start()

    def _stderr_reader_loop(self) -> None:
        assert self.proc and self.proc.stderr
        for raw in iter(self.proc.stderr.readline, b""):
            text = raw.decode("utf-8", errors="replace")
            self.send_output(text, "stderr")

    def _mi_reader_loop(self) -> None:
        assert self.proc and self.proc.stdout
        for raw in iter(self.proc.stdout.readline, b""):
            line = raw.decode("utf-8", errors="replace").rstrip("\r\n")
            if not line or line.strip() == "(gdb)":
                continue
            self._handle_mi_line(line)
        # Process exited
        for fut in list(self.pending.values()):
            if not fut.done():
                fut.set_result(("error", {"msg": "cuda-gdb exited"}))
        if not self.terminated:
            self.terminated = True
            self.send_event("terminated")

    def _handle_mi_line(self, line: str) -> None:
        # Console / target / log stream output
        if line[0] in "~@&":
            text = MIParser(line[1:]).parse_c_string()
            if line[0] == "~":
                with self.capture_lock:
                    if self.console_capture is not None:
                        self.console_capture.append(text)
                        return
                self.send_output(text, "console")
            elif line[0] == "@":
                self.send_output(text, "stdout")
            else:
                # & log output (only forward errors/warnings)
                if "error" in text.lower() or "warning" in text.lower():
                    self.send_output(text, "stderr")
            return

        # Tokenized result record: <token>^<class>[,<results>]
        m = re.match(r"^(\d+)\^([a-zA-Z_-]+)(?:,(.*))?$", line)
        if m:
            tok = int(m.group(1))
            rclass = m.group(2)
            payload = MIParser(m.group(3) or "").parse_results_dict()
            fut = self.pending.pop(tok, None)
            if fut and not fut.done():
                fut.set_result((rclass, payload))
            return

        # Async exec record: *<class>[,<results>]
        m_async = re.match(r"^\d*\*([a-zA-Z_-]+)(?:,(.*))?$", line)
        if m_async:
            aclass = m_async.group(1)
            payload = MIParser(m_async.group(2) or "").parse_results_dict()
            if aclass == "stopped":
                self._handle_stopped(payload)
            return

        # Untokenized program stdout (when inferior shares stdout)
        if line[0] not in "^*+=":
            self.send_output(line + "\n", "stdout")

    def _handle_stopped(self, payload: dict[str, Any]) -> None:
        reason = payload.get("reason", "")
        if reason in ("exited-normally", "exited", "exited-signalled"):
            exit_code = int(payload.get("exit-code", "0"), 0) if "exit-code" in payload else 0
            self.cuda_focus = None
            self.last_stop_frame = None
            self.send_event("exited", {"exitCode": exit_code})
            if not self.terminated:
                self.terminated = True
                self.send_event("terminated")
            return

        focus = payload.get("CudaFocus")
        self.cuda_focus = focus if isinstance(focus, dict) else None
        frame = payload.get("frame")
        self.last_stop_frame = frame if isinstance(frame, dict) else None
        self.var_refs.clear()

        dap_reason_map = {
            "breakpoint-hit": "breakpoint",
            "end-stepping-range": "step",
            "function-finished": "step",
            "location-reached": "step",
            "signal-received": "exception",
            "watchpoint-trigger": "data breakpoint",
        }
        dap_reason = dap_reason_map.get(reason, "pause")
        body: dict[str, Any] = {
            "reason": dap_reason,
            "threadId": 1,
            "allThreadsStopped": True,
        }
        if self.cuda_focus:
            body["description"] = (
                f"GPU kernel {self.cuda_focus.get('kernel', '?')} "
                f"block {self.cuda_focus.get('blockIdx', '?')} "
                f"thread {self.cuda_focus.get('threadIdx', '?')}"
            )
        self.send_event("stopped", body)

    def mi_send(self, cmd: str, timeout: float = 15.0) -> tuple[str, dict[str, Any]]:
        if not self.proc or not self.proc.stdin:
            return ("error", {"msg": "cuda-gdb is not running"})
        with self.mi_lock:
            tok = self.mi_token
            self.mi_token += 1
            fut: concurrent.futures.Future[tuple[str, dict[str, Any]]] = concurrent.futures.Future()
            self.pending[tok] = fut
            line = f"{tok}{cmd}\n".encode("utf-8")
            try:
                self.proc.stdin.write(line)
                self.proc.stdin.flush()
            except BrokenPipeError:
                self.pending.pop(tok, None)
                return ("error", {"msg": "broken pipe to cuda-gdb"})
        try:
            return fut.result(timeout=timeout)
        except concurrent.futures.TimeoutError:
            self.pending.pop(tok, None)
            return ("error", {"msg": f"timeout waiting for: {cmd}"})

    def mi_console(self, cmd: str, timeout: float = 15.0) -> tuple[str, str]:
        with self.capture_lock:
            self.console_capture = []
        try:
            rclass, payload = self.mi_send(f"-interpreter-exec console {mi_quote(cmd)}", timeout=timeout)
        finally:
            with self.capture_lock:
                captured = "".join(self.console_capture or [])
                self.console_capture = None
        if rclass == "error":
            return rclass, payload.get("msg", captured or "command failed")
        return rclass, captured

    # -------------------------------------------------------------------------
    # DAP Request Handlers
    # -------------------------------------------------------------------------
    def handle_request(self, req: dict[str, Any]) -> None:
        cmd = req.get("command", "")
        args = req.get("arguments") or {}

        if cmd == "initialize":
            self.send_response(
                req,
                {
                    "supportsConfigurationDoneRequest": True,
                    "supportsConditionalBreakpoints": True,
                    "supportsHitConditionalBreakpoints": True,
                    "supportsLogPoints": True,
                    "supportsEvaluateForHovers": True,
                    "supportsRestartRequest": True,
                    "supportsTerminateRequest": True,
                    "supportsSetVariable": True,
                    "supportsDisassembleRequest": True,
                },
            )
            return

        if cmd in ("launch", "attach"):
            self._handle_launch_or_attach(req, args, is_attach=(cmd == "attach"))
            return

        if cmd == "setBreakpoints":
            self._handle_set_breakpoints(req, args)
            return

        if cmd == "setExceptionBreakpoints":
            self.send_response(req, {"breakpoints": []})
            return

        if cmd == "configurationDone":
            self.send_response(req)
            if self.is_attach:
                pid = self.launch_config.get("processId") or self.launch_config.get("pid")
                rclass, payload = self.mi_send(f"-target-attach {pid}")
                if rclass == "error":
                    self.send_output(f"Attach failed: {payload.get('msg', '')}\n", "stderr")
                    self.send_event("terminated")
                else:
                    self.send_event("stopped", {"reason": "attach", "threadId": 1, "allThreadsStopped": True})
            else:
                run_cmd = "-exec-run --start" if self.launch_config.get("stopAtEntry") else "-exec-run"
                rclass, payload = self.mi_send(run_cmd)
                if rclass == "error":
                    self.send_output(f"Launch failed: {payload.get('msg', '')}\n", "stderr")
                    self.send_event("terminated")
            return

        if cmd == "threads":
            self._handle_threads(req)
            return

        if cmd == "stackTrace":
            self._handle_stack_trace(req)
            return

        if cmd == "scopes":
            self._handle_scopes(req, args)
            return

        if cmd == "variables":
            self._handle_variables(req, args)
            return

        if cmd == "evaluate":
            self._handle_evaluate(req, args)
            return

        if cmd == "setVariable":
            self._handle_set_variable(req, args)
            return

        if cmd == "disassemble":
            self._handle_disassemble(req, args)
            return

        if cmd == "continue":
            self.send_response(req, {"allThreadsContinued": True})
            rclass, payload = self.mi_send("-exec-continue")
            if rclass == "error":
                self.send_output(f"continue failed: {payload.get('msg', '')}\n", "stderr")
            return

        if cmd == "next":
            self.send_response(req)
            rclass, payload = self.mi_send("-exec-next")
            if rclass == "error":
                self.send_output(f"next failed: {payload.get('msg', '')}\n", "stderr")
            return

        if cmd == "stepIn":
            self.send_response(req)
            rclass, payload = self.mi_send("-exec-step")
            if rclass == "error":
                self.send_output(f"stepIn failed: {payload.get('msg', '')}\n", "stderr")
            return

        if cmd == "stepOut":
            self.send_response(req)
            rclass, payload = self.mi_send("-exec-finish")
            if rclass == "error":
                self.send_output(f"stepOut failed: {payload.get('msg', '')}\n", "stderr")
            return

        if cmd == "pause":
            self.send_response(req)
            if self.proc:
                try:
                    self.proc.send_signal(signal.SIGINT)
                except OSError:
                    pass
            return

        if cmd == "restart":
            self.send_response(req)
            if not self.is_attach:
                run_cmd = "-exec-run --start" if self.launch_config.get("stopAtEntry") else "-exec-run"
                rclass, payload = self.mi_send(run_cmd)
                if rclass == "error":
                    self.send_output(f"restart failed: {payload.get('msg', '')}\n", "stderr")
            return

        if cmd in ("terminate", "disconnect"):
            self.terminated = True
            self.send_response(req)
            if self.proc:
                try:
                    if self.is_attach and cmd == "disconnect":
                        self.mi_send("-target-detach", timeout=2.0)
                    self.mi_send("-gdb-exit", timeout=2.0)
                except Exception:
                    pass
                try:
                    self.proc.terminate()
                    self.proc.wait(timeout=2.0)
                except Exception:
                    try:
                        self.proc.kill()
                    except Exception:
                        pass
            self.send_event("terminated")
            return

        self.send_response(req, {})

    def _handle_launch_or_attach(self, req: dict[str, Any], args: dict[str, Any], is_attach: bool) -> None:
        self.launch_config = args
        self.is_attach = is_attach
        gdb_path = args.get("miDebuggerPath") or args.get("cudaGdbPath") or "cuda-gdb"
        cwd = args.get("cwd") or os.getcwd()
        program = args.get("program", "")

        try:
            self._start_gdb(gdb_path, cwd)
        except OSError as exc:
            self.send_response(req, success=False, message=f"Failed to start {gdb_path}: {exc}")
            return

        self.mi_send("-gdb-set pagination off")
        self.mi_send("-gdb-set breakpoint pending on")
        self.mi_send("-gdb-set print pretty on")
        self.mi_send("-enable-pretty-printing")

        if cwd and os.path.isdir(cwd):
            self.mi_send(f"-environment-cd {mi_quote(cwd)}")

        if program:
            rclass, payload = self.mi_send(f"-file-exec-and-symbols {mi_quote(program)}")
            if rclass == "error":
                self.send_response(req, success=False, message=payload.get("msg", f"Failed to load {program}"))
                return

        prog_args = args.get("args") or []
        if isinstance(prog_args, list) and prog_args:
            joined = " ".join(mi_quote(str(a)) for a in prog_args)
            self.mi_send(f"-exec-arguments {joined}")

        # Apply environment variables (supports both dict `env` and VS Code list `environment`)
        env_map = args.get("env")
        if isinstance(env_map, dict):
            for k, v in env_map.items():
                self.mi_console(f"set environment {k} {v}")
        env_list = args.get("environment")
        if isinstance(env_list, list):
            for item in env_list:
                if isinstance(item, dict) and item.get("name"):
                    self.mi_console(f"set environment {item['name']} {item.get('value', '')}")

        if args.get("breakOnKernelLaunch"):
            self.mi_send("-gdb-set cuda break_on_launch application")

        for setup in args.get("setupCommands") or []:
            text = setup.get("text", "") if isinstance(setup, dict) else str(setup)
            if not text:
                continue
            if text.startswith("-"):
                self.mi_send(text)
            else:
                self.mi_console(text)

        self.send_response(req)
        self.send_event("initialized")

    def _handle_set_breakpoints(self, req: dict[str, Any], args: dict[str, Any]) -> None:
        source = args.get("source") or {}
        path = source.get("path", "")
        bp_specs = args.get("breakpoints") or []

        # Remove previous breakpoints for this file
        old_ids = self.breakpoints_by_file.pop(path, [])
        if old_ids:
            self.mi_send("-break-delete " + " ".join(old_ids))

        new_ids: list[str] = []
        dap_bps: list[dict[str, Any]] = []
        for spec in bp_specs:
            line = spec.get("line")
            cond = (spec.get("condition") or "").strip()
            hit_cond = (spec.get("hitCondition") or "").strip()
            log_msg = (spec.get("logMessage") or "").strip()

            loc = f"{path}:{line}"
            if log_msg:
                # Use GDB dynamic printf (dprintf) for logpoints
                fmt = log_msg.replace('"', '\\"')
                if not fmt.endswith("\\n"):
                    fmt += "\\n"
                cmd = f'-dprintf-insert -f {mi_quote(loc)} {mi_quote(fmt)}'
            else:
                parts = ["-break-insert", "-f"]
                if hit_cond and hit_cond.isdigit():
                    parts.extend(["-i", str(max(0, int(hit_cond) - 1))])
                parts.append(mi_quote(loc))
                cmd = " ".join(parts)

            rclass, payload = self.mi_send(cmd)
            if rclass == "done" and isinstance(payload.get("bkpt"), dict):
                bkpt = payload["bkpt"]
                num = str(bkpt.get("number", ""))
                if num:
                    new_ids.append(num)
                    if cond and not log_msg:
                        # Use `condition -force` so GPU-only expressions like `threadIdx.x == 7`
                        # are accepted even before the CUDA device image is loaded.
                        self.mi_console(f"condition -force {num} {cond}")
                bp_line = int(bkpt.get("line", line)) if str(bkpt.get("line", "")).isdigit() else line
                dap_bps.append({"id": int(num) if num.isdigit() else 0, "verified": True, "line": bp_line})
            else:
                dap_bps.append({"verified": False, "line": line, "message": payload.get("msg", "")})

        if new_ids:
            self.breakpoints_by_file[path] = new_ids
        self.send_response(req, {"breakpoints": dap_bps})

    def _handle_threads(self, req: dict[str, Any]) -> None:
        threads: list[dict[str, Any]] = []
        if self.cuda_focus:
            f = self.cuda_focus
            label = (
                f"CUDA kernel {f.get('kernel', '0')} grid {f.get('grid', '?')} "
                f"block {f.get('blockIdx', '?')} thread {f.get('threadIdx', '?')} "
                f"[warp {f.get('warp', '?')} lane {f.get('lane', '?')}]"
            )
            threads.append({"id": 1, "name": label})
        else:
            rclass, payload = self.mi_send("-thread-info")
            if rclass == "done" and isinstance(payload.get("threads"), list):
                for t in payload["threads"]:
                    if isinstance(t, dict) and str(t.get("id", "")).isdigit():
                        tid = int(t["id"])
                        tname = t.get("name") or t.get("target-id") or f"Thread {tid}"
                        threads.append({"id": tid, "name": tname})
        if not threads:
            threads.append({"id": 1, "name": "Main Thread"})
        self.send_response(req, {"threads": threads})

    def _handle_stack_trace(self, req: dict[str, Any]) -> None:
        self.frame_map.clear()
        frames: list[dict[str, Any]] = []
        rclass, payload = self.mi_send("-stack-list-frames")
        if rclass == "done" and isinstance(payload.get("stack"), list):
            for idx, item in enumerate(payload["stack"]):
                f = item.get("frame", item) if isinstance(item, dict) else {}
                if not isinstance(f, dict):
                    continue
                level = int(f.get("level", idx))
                fid = idx + 1
                self.frame_map[fid] = level
                func = f.get("func", "??")
                if level == 0 and self.cuda_focus:
                    func = f"{func} [blk={self.cuda_focus.get('blockIdx')} thr={self.cuda_focus.get('threadIdx')}]"
                full = f.get("fullname") or f.get("file") or ""
                line = int(f["line"]) if str(f.get("line", "")).isdigit() else 0
                frame_obj: dict[str, Any] = {
                    "id": fid,
                    "name": func,
                    "line": line,
                    "column": 1,
                }
                addr = f.get("addr")
                if addr:
                    frame_obj["instructionPointerReference"] = str(addr)
                if full:
                    frame_obj["source"] = {"name": os.path.basename(full), "path": full}
                frames.append(frame_obj)
        self.send_response(req, {"stackFrames": frames, "totalFrames": len(frames)})

    def _alloc_var_ref(self, info: dict[str, Any]) -> int:
        self.var_ref_counter += 1
        ref = self.var_ref_counter
        self.var_refs[ref] = info
        return ref

    def _handle_scopes(self, req: dict[str, Any], args: dict[str, Any]) -> None:
        frame_id = args.get("frameId", 1)
        level = self.frame_map.get(frame_id, 0)
        scopes: list[dict[str, Any]] = []
        locals_ref = self._alloc_var_ref({"kind": "locals", "level": level})
        scopes.append({"name": "Locals", "variablesReference": locals_ref, "expensive": False})
        if self.cuda_focus:
            focus_ref = self._alloc_var_ref({"kind": "cuda_focus"})
            scopes.append({"name": "CUDA Focus", "variablesReference": focus_ref, "expensive": False})
        self.send_response(req, {"scopes": scopes})

    def _handle_variables(self, req: dict[str, Any], args: dict[str, Any]) -> None:
        ref = args.get("variablesReference", 0)
        info = self.var_refs.get(ref)
        variables: list[dict[str, Any]] = []
        if not info:
            self.send_response(req, {"variables": []})
            return

        if info["kind"] == "cuda_focus" and self.cuda_focus:
            for key in ("kernel", "grid", "blockIdx", "threadIdx", "device", "sm", "warp", "lane"):
                if key in self.cuda_focus:
                    variables.append({"name": key, "value": str(self.cuda_focus[key]), "variablesReference": 0})
            self.send_response(req, {"variables": variables})
            return

        if info["kind"] == "locals":
            level = info.get("level", 0)
            if level > 0:
                self.mi_send(f"-stack-select-frame {level}")
            rclass, payload = self.mi_send("-stack-list-variables --all-values")
            if level > 0:
                self.mi_send("-stack-select-frame 0")
            if rclass == "done" and isinstance(payload.get("variables"), list):
                for v in payload["variables"]:
                    if not isinstance(v, dict):
                        continue
                    name = v.get("name", "")
                    val = v.get("value", "")
                    vtype = v.get("type", "")
                    variables.append(
                        {
                            "name": name,
                            "value": str(val),
                            "type": str(vtype),
                            "evaluateName": name,
                            "variablesReference": 0,
                        }
                    )
        self.send_response(req, {"variables": variables})

    def _handle_set_variable(self, req: dict[str, Any], args: dict[str, Any]) -> None:
        name = args.get("name", "")
        value = args.get("value", "")
        rclass, payload = self.mi_send(f"-data-evaluate-expression {mi_quote(f'{name} = {value}')}")
        if rclass == "done":
            self.send_response(req, {"value": str(payload.get("value", value))})
        else:
            self.send_response(req, success=False, message=payload.get("msg", "Failed to set variable"))

    def _handle_disassemble(self, req: dict[str, Any], args: dict[str, Any]) -> None:
        mem_ref = str(args.get("memoryReference") or "$pc")
        inst_offset = int(args.get("instructionOffset") or 0)
        inst_count = max(1, int(args.get("instructionCount") or 32))
        # Disassemble around memoryReference (both host x86-64 and GPU SASS when in CUDA kernel)
        rclass, text = self.mi_console(f"disassemble {mem_ref}")
        instructions: list[dict[str, Any]] = []
        if rclass != "error" and text:
            all_insns: list[dict[str, Any]] = []
            cur_idx = 0
            for raw_line in text.splitlines():
                m = re.match(r"^\s*(=>)?\s*(0x[0-9a-fA-F]+)\s*(?:<([^>]+)>)?:\s*(.+)$", raw_line)
                if m:
                    if m.group(1):
                        cur_idx = len(all_insns)
                    addr = m.group(2)
                    sym = m.group(3) or ""
                    inst = m.group(4).strip()
                    item: dict[str, Any] = {"address": addr, "instruction": inst}
                    if sym:
                        item["symbol"] = sym
                    all_insns.append(item)
            if all_insns:
                start = max(0, cur_idx + inst_offset)
                instructions = all_insns[start : start + inst_count]
        self.send_response(req, {"instructions": instructions})

    def _refresh_cuda_focus(self, focus_text: str = "") -> None:
        text = focus_text
        if not text or "kernel" not in text.lower():
            _, text = self.mi_console("cuda kernel grid block thread device sm warp lane")
        # Example: [Switching focus to CUDA kernel 0, grid 1, block (0,0,0), thread (5,0,0), device 0, sm 0, warp 0, lane 5]
        m = re.search(
            r"kernel\s+(\d+).*?grid\s+(\d+).*?block\s+(\([^)]+\)).*?thread\s+(\([^)]+\))"
            r".*?device\s+(\d+).*?sm\s+(\d+).*?warp\s+(\d+).*?lane\s+(\d+)",
            text,
            re.IGNORECASE | re.DOTALL,
        )
        if m:
            self.cuda_focus = {
                "kernel": m.group(1),
                "grid": m.group(2),
                "blockIdx": m.group(3),
                "threadIdx": m.group(4),
                "device": m.group(5),
                "sm": m.group(6),
                "warp": m.group(7),
                "lane": m.group(8),
            }

    def _handle_evaluate(self, req: dict[str, Any], args: dict[str, Any]) -> None:
        expr = (args.get("expression") or "").strip()
        context = args.get("context", "repl")
        frame_id = args.get("frameId")
        level = self.frame_map.get(frame_id, 0) if frame_id else 0

        if not expr:
            self.send_response(req, {"result": "", "variablesReference": 0})
            return

        if level > 0:
            self.mi_send(f"-stack-select-frame {level}")

        try:
            # Explicit GDB console command in REPL (supports `-exec ...` and direct CUDA/GDB commands)
            is_console = False
            console_cmd = expr
            if expr.startswith("-exec "):
                is_console = True
                console_cmd = expr[6:].strip()
            elif context == "repl" and re.match(
                r"^(info|cuda|set|show|print|p|x/|bt|backtrace|disas|disassemble|frame|up|down|list|help)\b",
                expr,
            ):
                is_console = True

            if is_console:
                rclass, text = self.mi_console(console_cmd)
                if rclass == "error":
                    self.send_response(req, success=False, message=text)
                    return
                # If the user switched CUDA focus (`cuda block ... thread ...`), refresh DAP UI!
                if re.match(r"^cuda\s+", console_cmd):
                    self._refresh_cuda_focus(text)
                    self.var_refs.clear()
                    self.send_event("stopped", {"reason": "focus", "threadId": 1, "allThreadsStopped": True})
                self.send_response(req, {"result": text.rstrip("\n"), "variablesReference": 0})
                return

            rclass, payload = self.mi_send(f"-data-evaluate-expression {mi_quote(expr)}")
            if rclass == "done":
                self.send_response(req, {"result": str(payload.get("value", "")), "variablesReference": 0})
                return

            if context == "repl":
                # Fallback to console command in REPL
                rclass2, text2 = self.mi_console(expr)
                if rclass2 != "error":
                    self.send_response(req, {"result": text2.rstrip("\n"), "variablesReference": 0})
                    return

            self.send_response(req, success=False, message=payload.get("msg", f"Cannot evaluate '{expr}'"))
        finally:
            if level > 0:
                self.mi_send("-stack-select-frame 0")

    def run(self) -> None:
        while True:
            req = self._read_dap()
            if req is None:
                break
            if req.get("type") == "request":
                self.handle_request(req)


if __name__ == "__main__":
    CudaGdbDapAdapter().run()
