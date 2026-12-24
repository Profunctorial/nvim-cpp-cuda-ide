# Keybindings & Custom Commands Reference

**Leader key:** `<Space>` (both `<leader>` and `<localleader>`).  
Press `<Space>` and pause briefly in Neovim to browse all groups interactively via **which-key**, or press `<leader>sk` to fuzzy-search every active keybinding with Telescope.

---

## Core Editing, Tabs, Folding, Windows & Terminal

| Mode | Keymap | Action |
|---|---|---|
| `n` | `<Esc>` | Clear search highlights |
| `n` | `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` | Move focus to Left / Down / Up / Right split window |
| `n` | `<S-h>` / `<S-l>` (or `[b` / `]b`) | Switch to previous / next open editor tab (`bufferline`) |
| `n` | `<leader>bk` | Close current buffer tab without breaking split layout |
| `n` | `<leader>bp` / `<leader>bP` / `<leader>bO` | Pin tab / Close non-pinned tabs / Close all other tabs |
| `n` | `<leader>;` | Pick & jump via interactive Breadcrumbs winbar (`dropbar`) |
| `n` | `\` | Open/close Neo-tree file explorer revealed at current file |
| `n` | `<leader>e` | Toggle Neo-tree file explorer |
| `n` | `<C-\>` | Toggle integrated horizontal terminal (`toggleterm`) |
| `n` | `<leader>tt` | Toggle floating terminal (`toggleterm`) |
| `t` | `<Esc><Esc>` | Exit terminal mode back to Normal mode |
| `n` | `za` / `zR` / `zM` / `zK` | Toggle fold / Open all folds / Close all folds / Peek fold (`nvim-ufo`) |
| `n` / `v` | `gcc` / `gc` | Toggle line / block comment (`// ...` for C/C++/CUDA) |
| `n` / `x` / `o` | `s` / `S` | **Flash Jump** / Flash Treesitter Select (`flash.nvim`) |
| `n` / `v` | `gza` / `gzd` / `gzr` | Add / delete / replace surrounding pairs (`mini.surround`) |
| `n` / `x` / `o` | `af`/`if`, `ac`/`ic`, `aa`/`ia`, `al`/`il` | Treesitter textobjects: function/kernel, class/struct, parameter, loop |
| `n` | `]f`/`[f`, `]C`/`[C`, `]a`/`[a` | Jump to next / previous function, class/struct, or parameter |
| `n` | `<leader>c>` / `<leader>c<` | Swap parameter under cursor with next / previous |
| `n` / `v` | `<C-Space>` | Treesitter incremental selection: init / expand syntax node |
| `v` | `<BS>` | Treesitter incremental selection: shrink syntax node |
| `n` | `q` | Close analysis/PTX/SASS/IWYU scratch report window |

### Completion (`blink.cmp` + `LuaSnip`)

| Mode | Keymap | Action |
|---|---|---|
| `i` | `<CR>` | Accept completion item |
| `i` | `<Tab>` | Jump to next snippet placeholder or select next item |
| `i` | `<S-Tab>` | Jump to previous snippet placeholder or select previous item |
| `i` | `<C-Space>` | Manually trigger completion menu / toggle docs |
| `i` | `<C-n>` / `<C-p>` | Next / previous completion item |
| `i` | `<C-e>` | Hide completion menu |
| `i` | `<C-y>` | Accept completion item (default preset) |

---

## Search, Fuzzy Finding & Workspace Replace (`Telescope` + `grug-far`)

### Main Telescope & Replace Keymaps

| Mode | Keymap | Action |
|---|---|---|
| `n` | `<leader>sf` | Find files in workspace (ignores `build/`, `.cache/`, `.o`, `.cubin`) |
| `n` | `<leader>sg` | Live grep across workspace (`ripgrep`) |
| `n` | `<leader>sw` | Grep word under cursor across workspace |
| `n` | `<leader>s/` | Live grep in currently open buffers only |
| `n` | `<leader>/` | Fuzzy search within current buffer |
| `n` | `<leader><leader>` | Switch between open buffers |
| `n` | `<leader>so` | Search document symbols / outline (functions, kernels, structs) |
| `n` | `<leader>sS` | Search workspace symbols (LSP dynamic search) |
| `n` | `<leader>sd` | Search diagnostics across workspace |
| `n` | `<leader>st` | Search `TODO` / `FIXME` / `PERF` / `HACK` comments |
| `n` | `<leader>s.` | Search recently opened files |
| `n` | `<leader>sr` | Resume last Telescope picker |
| `n` | `<leader>sk` | Search all keymaps |
| `n` | `<leader>sh` | Search Neovim help tags |
| `n` | `<leader>ss` | Select any built-in Telescope picker |
| `n` | `<leader>sn` | Search files inside Neovim config (`~/.config/nvim`) |
| `n` / `v` | `<leader>sR` | **Project-wide Search & Replace** (`grug-far`, VS Code `Ctrl+Shift+H`) |
| `n` / `v` | `<leader>sW` | **Search & Replace** word under cursor / selection across workspace |

### Inside Any Telescope Picker

| Keymap | Action |
|---|---|
| `<C-j>` / `<C-k>` (or `<C-n>` / `<C-p>`) | Move to next / previous result |
| `<CR>` | Open selected file / jump to result |
| `<C-v>` / `<C-x>` / `<C-t>` | Open result in vertical split / horizontal split / new tab |
| `<C-u>` / `<C-d>` | Scroll preview window up / down |
| `<C-q>` | Send results to **Trouble** panel (inspect/navigate all matches) |
| `<Esc>` | Close Telescope (or switch to normal mode in prompt) |

---

## LSP, C++ & CUDA (`clangd` + `clangd_extensions` + `conform`)

| Mode | Keymap | Action |
|---|---|---|
| `n` | `gd` or `grd` | Go to definition |
| `n` | `gr` or `grr` | Find references |
| `n` | `gI` or `gri` | Go to implementation |
| `n` | `gD` or `grD` | Go to declaration |
| `n` | `<leader>D` or `grt` | Go to type definition |
| `n` | `gO` or `<leader>so` | Document symbols (Telescope) |
| `n` | `gW` or `<leader>sS` | Workspace symbols (Telescope) |
| `n` | `K` | Hover documentation (shows underlying types via `ShowAKA`) |
| `n` | `grn` or `<leader>cr` | Rename symbol across project |
| `n` / `x` | `gra` or `<leader>ca` | Code action (apply clang-tidy fix-its, add includes, etc.) |
| `n` / `v` | `<leader>f` | Format buffer (`clang-format` / `cmake-format` / `stylua`) |
| `n` | `<leader>ch` or `<A-o>` | **Switch Header / Source** (`.h`/`.hpp`/`.cuh` ↔ `.cpp`/`.cc`/`.cxx`/`.c`/`.cu`) — uses `clangd` first with automatic `src/`↔`include/` fallback |
| `n` | `<leader>cI` / `<leader>cO` | **Call Hierarchy**: Incoming Calls ("who calls this?") / Outgoing Calls |
| `n` | `<leader>cD` | **Generate Doxygen Docstring** (`/** @brief ... @param ... */` via `neogen`) |
| `n` | `<leader>cA` | View Clang AST (`:ClangdAST`) |
| `n` | `<leader>ci` | Show Clang symbol info (`:ClangdSymbolInfo`) |
| `n` | `<leader>ct` | Show C++ type hierarchy (`:ClangdTypeHierarchy`) |
| `n` | `<leader>cm` | Show `clangd` memory usage (`:ClangdMemoryUsage`) |

---

## Diagnostics & IDE Panels (`Trouble` + Native)

| Mode | Keymap | Action |
|---|---|---|
| `n` | `]d` / `[d` | Jump to next / previous diagnostic (with float) |
| `n` | `<leader>cd` | Open diagnostic float for current line |
| `n` | `<leader>xd` | Open buffer diagnostics in location list |
| `n` | `<leader>xx` | Toggle workspace diagnostics panel (Trouble — VS Code Problems) |
| `n` | `<leader>xX` | Toggle current buffer diagnostics panel (Trouble) |
| `n` | `<leader>cs` | Toggle document symbols outline (Trouble) |
| `n` | `<leader>cl` | Toggle LSP definitions/references sidebar (Trouble) |
| `n` | `<leader>xL` | Toggle location list (Trouble) |
| `n` | `<leader>xQ` | Toggle quickfix list (Trouble — clickable `make`/CMake/NVCC errors) |

---

## Integrated Build & Tasks (`overseer.nvim` + `cmake-tools.nvim`)

No second terminal required: run `make`, CMake, or `.vscode/tasks.json` directly inside Neovim. GCC, Clang, and NVCC errors automatically populate Quickfix (`<leader>xQ`) and inline Diagnostics, and build status appears live in the status bar.

### Make & Universal IDE Build (`overseer.nvim`)

| Mode | Keymap | Command | Action |
|---|---|---|---|
| `n` | `<F7>` | `:SmartBuild` | **Smart Build** — runs `make` if `Makefile` exists, else `:CMakeBuild` |
| `n` | `<leader>bm` | `:MakeBuild [target]` | Run `make` inside Neovim (parses GCC/Clang/NVCC errors to Quickfix) |
| `n` | `<leader>bM` or `<leader>bR` | `:OverseerRun` | Pick any `Makefile` target, `.vscode/tasks.json` task, or template |
| `n` | `<leader>ba` | `:OverseerRestartLast` | Re-run the most recent build task |
| `n` | `<leader>bw` | `:OverseerWatchLast` | Watch & auto-rebuild last task whenever you save a file |
| `n` | `<leader>bo` | `:OverseerToggle` | Toggle bottom build output / task list panel |
| `n` | `<leader>bx` | `:OverseerTaskAction` | Manage running task (stop, open float/split, watch, dispose) |
| `n` | `<leader>b$` | `:OverseerShell` | Run any custom shell command as an Overseer task |

### CMake (`cmake-tools.nvim`)

| Mode | Keymap | Command | Action |
|---|---|---|---|
| `n` | `<leader>bg` | `:CMakeGenerate` | Configure CMake (`-GNinja -DCMAKE_EXPORT_COMPILE_COMMANDS=1`) |
| `n` | `<leader>bb` | `:CMakeBuild` | Build active CMake target |
| `n` | `<leader>br` | `:CMakeRun` | Run active CMake target in integrated terminal |
| `n` | `<leader>bd` | `:CMakeDebug` | Debug active CMake target via DAP |
| `n` | `<leader>bt` | `:CMakeSelectBuildType` | Select build type (`Debug`, `Release`, `RelWithDebInfo`, ...) |
| `n` | `<leader>bs` | `:CMakeSelectBuildTarget` | Select CMake build target |
| `n` | `<leader>bl` | `:CMakeSelectLaunchTarget` | Select CMake launch target |
| `n` | `<leader>bT` | `:CMakeRunTest` | Run CMake CTest suite |
| `n` | `<leader>bc` | `:CMakeClean` | Clean CMake build directory |

---

## Unit Testing (`neotest` + `neotest-gtest`)

Run and debug individual GoogleTest (`TEST`, `TEST_F`, `TEST_P`) cases directly under your cursor with inline pass/fail status icons.

| Mode | Keymap | Action |
|---|---|---|
| `n` | `<leader>nr` | Run nearest unit test under cursor |
| `n` | `<leader>nf` | Run all unit tests in current file |
| `n` | `<leader>nd` | **Debug nearest unit test under cursor** (`codelldb` via `nvim-dap`) |
| `n` | `<leader>ns` | Toggle Neotest summary tree sidebar (press `C` on marked tests or `:ConfigureGtest` to assign executable) |
| `n` | `<leader>nc` | Auto-configure all GoogleTest executables from CMake/CTest (`:ConfigureGtestAll`) |
| `n` | `<leader>no` / `<leader>nO` | Open test output popup / Toggle test output panel |
| `n` | `<leader>nw` | Watch current test file & re-run on save |
| `n` | `<leader>nx` | Stop running test |
| `n` | `]n` / `[n` | Jump to next / previous failed test |

---

## Debugging (`nvim-dap` + `dap-ui` + `nvim-dap-virtual-text` + `cuda-gdb` / `codelldb` / `gdb`)

Inline variable values appear automatically next to your code via **`nvim-dap-virtual-text`** in both host C++ and GPU `__global__` CUDA kernels (updated on every step and on GPU block/thread focus switches).

### Standard Debugger Controls

| Mode | Keymap | Action |
|---|---|---|
| `n` | `<F5>` or `<leader>dc` | Start / Continue debug session (auto-detects ELF binary in `build/` or project root) |
| `n` | `<F10>` or `<leader>dn` | Step Over (next) |
| `n` | `<F11>` or `<leader>di` | Step Into |
| `n` | `<F12>` or `<leader>do` | Step Out |
| `n` | `<F9>` or `<leader>db` | Toggle **persistent** breakpoint (saved across restarts) |
| `n` | `<leader>dB` | Set persistent conditional breakpoint (e.g. `threadIdx.x == 0 && blockIdx.x == 1`) |
| `n` | `<leader>dl` | Set persistent logpoint (prints message without stopping) |
| `n` | `<leader>dC` | Clear all persisted breakpoints |
| `n` | `<leader>dD` | Toggle **Disassembly View** (`nvim-dap-disasm` — host x86-64 & GPU SASS) |
| `n` | `<leader>dE` | Set/toggle DAP environment vars (e.g. `CUDA_LAUNCH_BLOCKING=1`, `CUDA_VISIBLE_DEVICES=0`) |
| `n` | `<leader>dJ` | Load `.vscode/launch.json` configurations (also auto-loaded per workspace) |
| `n` | `<leader>dr` | Run to cursor |
| `n` | `<leader>dR` | Restart debug session |
| `n` | `<leader>dx` | Terminate debug session |
| `n` | `<leader>du` | Toggle DAP UI (scopes, watches, stacks, breakpoints, REPL, console) |
| `n` | `<leader>dv` | Toggle inline variable virtual text (`nvim-dap-virtual-text`) |
| `n` / `v` | `<leader>de` | Evaluate expression under cursor / selection in floating window |
| `n` | `<leader>dp` | Hover preview variable value |

### CUDA-GDB GPU Inspection Keymaps & Commands

| Mode | Keymap | Command | Action |
|---|---|---|---|
| `n` | `<leader>dK` | `:CudaKernels` | Run `info cuda kernels` in active `cuda-gdb` session |
| `n` | `<leader>dT` | `:CudaThreads` | Run `info cuda threads` |
| `n` | `<leader>dW` | `:CudaWarps` | Run `info cuda warps` |
| `n` | `<leader>dL` | `:CudaLanes` | Run `info cuda lanes` |
| `n` | `<leader>dF` | `:CudaFocus [target]` | Switch GPU focus (e.g. `block (0,0,0) thread (0,0,0)`) and refresh UI/virtual text |
| `n` | `<leader>dM` | `:CudaMemcheckToggle` | Run NVIDIA `compute-sanitizer --tool memcheck` |
| `n` | `<leader>dG` | `:CudaGdbTerminal [bin]` | Open interactive `cuda-gdb` split terminal for raw SASS/registers |
| — | — | `:CudaGdbExec <cmd>` | Send any raw GDB/CUDA-GDB command to active DAP session |

---

## Static Analysis & CUDA Kernel Engineering Tools

| Mode | Keymap | Command | Action |
|---|---|---|---|
| `n` | `<leader>at` | `:ClangTidyFile` | Run standalone `clang-tidy` on current file → Trouble/Quickfix |
| `n` | `<leader>ac` | `:CppcheckProject` | Run project-wide `cppcheck` (includes `.cu`) → Trouble/Quickfix |
| `n` | `<leader>as` | `:ClangStaticAnalyze` | Run Clang Static Analyzer (`clang++ --analyze`) → Trouble/Quickfix |
| `n` | `<leader>ai` | `:IwyuFile` | Run `include-what-you-use` on current file → scratch report |
| `n` | `<leader>ap` | `:CudaResourceUsage [sm_XX]` | Inspect NVCC `ptxas -v` registers/thread, shared mem, cmem & **lmem spills** |
| `n` | `<leader>aP` | `:CudaViewPtx [sm_XX]` | Compile current `.cu` to **PTX** and view with Godbolt-style source sync |
| `n` | `<leader>aS` | `:CudaViewSass [sm_XX]` | Compile current `.cu` to cubin & view **SASS** with inline source (`nvdisasm -gi -c`) |
| `n` | `<leader>aA` | `:CppViewAsm [-O3]` | Compile current C/C++ file to **Intel assembly** (`-O3 -march=native`) with Godbolt-style `.loc` sync |
| `n` | `<leader>aF` | `:ProfilePerf [bin]` | Profile CPU hardware counters (IPC, cache/branch misses) via `perf stat -d` |
| `n` | `<leader>aV` | `:ProfileValgrind [tool] [bin]` | Run Valgrind (`memcheck`/`cachegrind`/`callgrind`/`massif`) on binary |
| `n` | `<leader>aN` | `:CudaProfileNsys [bin]` | Profile GPU + CPU timeline via NVIDIA Nsight Systems (`nsys`) |
| `n` | `<leader>aC` | `:CudaProfileNcu [bin]` | Profile CUDA kernel roofline/occupancy via NVIDIA Nsight Compute (`ncu`) |
| `n` | `<leader>am` | `:CudaSanitizer memcheck` | Run NVIDIA `compute-sanitizer --tool memcheck` |
| `n` | `<leader>ar` | `:CudaSanitizer racecheck` | Run NVIDIA `compute-sanitizer --tool racecheck` (shared mem races) |
| `n` | `<leader>au` | `:CudaSanitizer initcheck` | Run NVIDIA `compute-sanitizer --tool initcheck` (uninitialized global mem) |
| `n` | `<leader>ay` | `:CudaSanitizer synccheck` | Run NVIDIA `compute-sanitizer --tool synccheck` (warp/barrier sync bugs) |
| `n` | `<leader>ab` | `:BearGenerate [cmd]` | Run `bear -- <build cmd>` to generate `compile_commands.json` |

---

## Git & Source Control (`gitsigns.nvim` + `diffview.nvim` + `neogit` + `git-conflict.nvim` + `Telescope`)

| Mode | Keymap | Action |
|---|---|---|
| `n` | `<leader>gg` / `<leader>gC` | Open interactive **Neogit** status UI / Commit (`neogit`) |
| `n` | `]c` / `[c` | Jump to next / previous git hunk |
| `n` | `<leader>hs` | Stage hunk under cursor |
| `n` | `<leader>hr` | Reset hunk under cursor |
| `n` | `<leader>hp` | Preview hunk diff inline |
| `n` | `<leader>hb` | Show full git blame for current line |
| `n` | `<leader>hd` | Diff current file against git index |
| `n` | `<leader>gd` | Open multi-file side-by-side Git Diffview (`:DiffviewOpen`) |
| `n` | `<leader>gh` | Open current file Git commit history (`:DiffviewFileHistory %`) |
| `n` | `<leader>gH` | Open repository Git commit history (`:DiffviewFileHistory`) |
| `n` | `<leader>gq` | Close Git Diffview |
| `n` | `<leader>gs` | Search modified Git files (`Telescope git_status`) |
| `n` | `<leader>gc` | Browse Git commits (`Telescope git_commits`) |
| `n` | `co` / `ct` / `cb` / `c0` | Merge conflict: Choose Ours / Theirs / Both / None (`git-conflict.nvim`) |
| `n` | `]x` / `[x` / `<leader>gx` | Next / Previous merge conflict / List all conflicts in Quickfix |
| `n` | `<leader>tb` | Toggle inline git blame virtual text |

---

## C++ & CUDA Inference Snippets (`LuaSnip`)

Type trigger in Insert mode and press `<CR>` or `<Tab>` to expand and jump between placeholders:

| Trigger | Expands To |
|---|---|
| `kernel` | `__global__ void` kernel with grid-stride loop |
| `launch` | `blocks`/`threads` kernel launch + `CUDA_CHECK(cudaGetLastError())` + sync |
| `cudacheck` | Thread-safe `CUDA_CHECK(call)` macro |
| `cudatimer` | `cudaEvent_t` GPU latency timing block (ms) |
| `shm` | `__shared__` memory tile + `__syncthreads()` |
| `gtest` / `gtestf` | GoogleTest `TEST(Suite, Case)` / `TEST_F(Fixture, Case)` |
| `bench` | High-resolution `std::chrono::steady_clock` C++ timer |
| `torchop` | PyTorch `TORCH_LIBRARY` + `TORCH_LIBRARY_IMPL(..., CUDA, ...)` boilerplate |

---

## Sessions & Feature Toggles (`<leader>q*`, `<leader>t*`)

| Mode | Keymap | Action |
|---|---|---|
| `n` | `<leader>qs` | Restore saved workspace session for current directory (`persistence.nvim`) |
| `n` | `<leader>ql` | Restore last Neovim session |
| `n` | `<leader>qd` | Don't save current session on exit |
| `n` | `<leader>th` | Toggle LSP inlay hints (parameter names, deduced types) |
| `n` | `<leader>tf` | Toggle format-on-save (`conform.nvim`) |
| `n` | `<leader>td` | Toggle diagnostics between wrapped `virtual_lines` and compact `virtual_text` |
| `n` | `<leader>tl` | Toggle automatic `cppcheck` lint on open/save |
| `n` | `<leader>tc` | Toggle sticky function/kernel context header (`treesitter-context`) |
| `n` | `<leader>tb` | Toggle inline git blame line |
| `n` | `<leader>tt` | Toggle floating terminal |
