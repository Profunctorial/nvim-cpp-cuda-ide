-- Static & Dynamic Analysis Suite for C++ / CUDA AI Inference Engineering
--
-- Static Analysis:
--   1. clang-tidy (continuous via clangd --clang-tidy + on-demand :ClangTidyFile)
--   2. cppcheck 2.19 (automatic on save via nvim-lint + project-wide :CppcheckProject)
--   3. Clang Static Analyzer (path-sensitive interprocedural analysis :ClangStaticAnalyze)
--   4. Include-What-You-Use (:IwyuFile — trims heavy C++/CUDA template header compile times)
--
-- CUDA Inference / Kernel Engineering Analysis:
--   5. NVCC PTXAS Resource & Register-Spill Inspector (:CudaResourceUsage)
--      -> shows registers/thread, shared mem, constant mem, stack frame, local mem (lmem) spills!
--   6. PTX & SASS Disassembly Viewers (:CudaViewPtx, :CudaViewSass)
--      -> inspect fused ops, LDG/LDS/STG memory instructions, warp divergence, line mapping
--   7. NVIDIA compute-sanitizer suite (:CudaSanitizer memcheck|racecheck|initcheck|synccheck)
--      -> illegal memory accesses, shared-memory races, uninitialized memory, barrier sync bugs
--   8. Bear compile_commands.json generator (:BearGenerate)

return {
  {
    'mfussenegger/nvim-lint',
    event = { 'BufReadPre', 'BufNewFile' },
    config = function()
      local lint = require 'lint'

      -- =====================================================================
      -- Helper Utilities: compile_commands.json Flag Extraction & CUDA Paths
      -- =====================================================================
      local function find_compile_commands(file)
        local start_dir = (file and file ~= '' and vim.fs.dirname(file)) or vim.fn.expand '%:p:h'
        local found = vim.fs.find('compile_commands.json', {
          upward = true,
          path = start_dir,
        })
        return found[1]
      end

      -- Split a shell command string (from compile_commands.json) into tokens
      local function split_shell_args(cmd_str)
        local args = {}
        local i, len = 1, #cmd_str
        while i <= len do
          while i <= len and cmd_str:sub(i, i):match '%s' do
            i = i + 1
          end
          if i > len then
            break
          end
          local buf = {}
          local quote = nil
          while i <= len do
            local ch = cmd_str:sub(i, i)
            if quote then
              if ch == quote then
                quote = nil
              elseif ch == '\\' and quote == '"' and i < len then
                i = i + 1
                table.insert(buf, cmd_str:sub(i, i))
              else
                table.insert(buf, ch)
              end
            else
              if ch:match '%s' then
                break
              elseif ch == '"' or ch == "'" then
                quote = ch
              elseif ch == '\\' and i < len then
                i = i + 1
                table.insert(buf, cmd_str:sub(i, i))
              else
                table.insert(buf, ch)
              end
            end
            i = i + 1
          end
          if #buf > 0 then
            table.insert(args, table.concat(buf))
          end
        end
        return args
      end

      local function resolve_path(base_dir, p)
        if not p or p == '' then
          return p
        end
        if p:sub(1, 1) == '/' then
          return p
        end
        return vim.fs.normalize(base_dir .. '/' .. p)
      end

      --- Extract -I, -isystem, -D, and -std= flags for `file` from compile_commands.json
      --- (with fallback to <project_root>/include if present).
      ---@return { includes: string[], defines: string[], std: string|nil, cdb_path: string|nil }
      local function get_project_flags(file)
        local res = { includes = {}, defines = {}, std = nil, cdb_path = nil }
        local seen_inc, seen_def = {}, {}

        local function add_inc(flag, dir)
          if not dir or dir == '' then
            return
          end
          local key = flag .. ':' .. dir
          if not seen_inc[key] then
            seen_inc[key] = true
            if flag == '-I' then
              table.insert(res.includes, '-I' .. dir)
            else
              table.insert(res.includes, flag)
              table.insert(res.includes, dir)
            end
          end
        end

        local function add_def(d)
          if d and d ~= '' and not seen_def[d] then
            seen_def[d] = true
            table.insert(res.defines, '-D' .. d)
          end
        end

        local real_file = (file and file ~= '' and (vim.uv.fs_realpath(file) or file)) or ''
        local cc = find_compile_commands(file)
        res.cdb_path = cc

        if cc and vim.fn.filereadable(cc) == 1 then
          local ok, entries = pcall(vim.json.decode, table.concat(vim.fn.readfile(cc), '\n'))
          if ok and type(entries) == 'table' then
            local matched = {}
            for _, entry in ipairs(entries) do
              local ef = entry.file or ''
              if ef ~= '' then
                local real_ef = vim.uv.fs_realpath(ef) or ef
                if real_ef == real_file or ef == file then
                  table.insert(matched, entry)
                end
              end
            end
            -- For header files (.h/.hpp/.cuh) or newly created files not yet in CDB, merge all entries' includes/defines
            local source_entries = (#matched > 0) and matched or entries
            for _, entry in ipairs(source_entries) do
              local base_dir = entry.directory or vim.fs.dirname(cc)
              local tokens = entry.arguments or (entry.command and split_shell_args(entry.command)) or {}
              local idx = 1
              while idx <= #tokens do
                local tok = tokens[idx]
                if tok == '-I' and tokens[idx + 1] then
                  add_inc('-I', resolve_path(base_dir, tokens[idx + 1]))
                  idx = idx + 1
                elseif tok:match '^%-I.+' then
                  add_inc('-I', resolve_path(base_dir, tok:sub(3)))
                elseif tok == '-isystem' and tokens[idx + 1] then
                  add_inc('-isystem', resolve_path(base_dir, tokens[idx + 1]))
                  idx = idx + 1
                elseif tok:match '^%-isystem=.+' then
                  add_inc('-isystem', resolve_path(base_dir, tok:sub(10)))
                elseif tok == '-D' and tokens[idx + 1] then
                  add_def(tokens[idx + 1])
                  idx = idx + 1
                elseif tok:match '^%-D.+' then
                  add_def(tok:sub(3))
                elseif tok:match '^%-std=.+' and not res.std then
                  res.std = tok
                end
                idx = idx + 1
              end
            end
          end
        end

        -- Always check for a nearby include/ directory as fallback
        local root = cc and vim.fs.dirname(cc)
          or vim.fs.root(file ~= '' and file or vim.fn.getcwd(), { 'CMakeLists.txt', '.git', '.clangd' })
          or vim.fn.getcwd()
        if root then
          local inc_dir = root .. '/include'
          if vim.fn.isdirectory(inc_dir) == 1 then
            add_inc('-I', inc_dir)
          end
        end

        return res
      end

      -- Detect CUDA installation path (/usr/local/cuda on NVIDIA official, /usr/lib/cuda on Debian/Ubuntu apt)
      local function get_cuda_path()
        local candidates = {
          vim.env.CUDA_HOME or '',
          vim.env.CUDA_PATH or '',
          '/usr/local/cuda',
          '/usr/lib/cuda',
        }
        for _, candidate in ipairs(candidates) do
          if candidate ~= '' and vim.fn.isdirectory(candidate) == 1 then
            return candidate
          end
        end
        return '/usr/lib/cuda'
      end

      -- Detect GPU compute capability once (falls back to sm_61 / CUDA_ARCH env var)
      local cached_cuda_arch = nil
      local function get_cuda_arch()
        if vim.env.CUDA_ARCH and vim.env.CUDA_ARCH ~= '' then
          return vim.env.CUDA_ARCH
        end
        if cached_cuda_arch then
          return cached_cuda_arch
        end
        local out = vim.fn.system 'nvidia-smi --query-gpu=compute_cap --format=csv,noheader 2>/dev/null'
        local cap = out and out:match '(%d+%.%d+)'
        if cap then
          cached_cuda_arch = 'sm_' .. cap:gsub('%.', '')
        else
          cached_cuda_arch = 'sm_61'
        end
        return cached_cuda_arch
      end

      -- =====================================================================
      -- Live cppcheck Linter via nvim-lint (C/C++ and CUDA-aware variant)
      -- =====================================================================
      local base_cppcheck = lint.linters.cppcheck

      local function make_cppcheck_linter(is_cuda)
        return function()
          local l = vim.deepcopy(base_cppcheck)
          local file = vim.api.nvim_buf_get_name(0)
          local flags = get_project_flags(file)
          local args = {
            '--enable=warning,style,performance,portability',
            '--inconclusive',
            '--language=c++',
            '--std=c++20',
            '--inline-suppr',
            '--suppress=missingIncludeSystem',
            '--suppress=unmatchedSuppression',
          }
          if is_cuda then
            table.insert(args, '--suppress=syntaxError')
            table.insert(args, '--suppress=shiftTooManyBits')
          end
          for _, inc in ipairs(flags.includes) do
            if inc:match '^%-I' then
              table.insert(args, inc)
            end
          end
          for _, def in ipairs(flags.defines) do
            table.insert(args, def)
          end
          table.insert(args, '--template={file}:{line}:{column}: [{id}] {severity}: {message}')
          table.insert(args, file)
          l.args = args
          return l
        end
      end

      lint.linters.cppcheck = make_cppcheck_linter(false)
      -- CUDA files use <<<grid, block>>> launch syntax which cppcheck can misread as bit-shifts
      lint.linters.cppcheck_cuda = make_cppcheck_linter(true)

      lint.linters_by_ft = {
        c = { 'cppcheck' },
        cpp = { 'cppcheck' },
        cuda = { 'cppcheck_cuda' },
      }

      -- Toggleable live cppcheck linting
      vim.g.cppcheck_auto_lint = true
      local lint_augroup = vim.api.nvim_create_augroup('cpp-cuda-lint', { clear = true })
      vim.api.nvim_create_autocmd({ 'BufEnter', 'BufWritePost' }, {
        group = lint_augroup,
        callback = function()
          if vim.g.cppcheck_auto_lint and vim.bo.modifiable and vim.fn.filereadable(vim.api.nvim_buf_get_name(0)) == 1 then
            lint.try_lint()
          end
        end,
      })

      vim.keymap.set('n', '<leader>tl', function()
        vim.g.cppcheck_auto_lint = not vim.g.cppcheck_auto_lint
        vim.notify('Auto cppcheck lint: ' .. (vim.g.cppcheck_auto_lint and 'ON' or 'OFF'))
      end, { desc = '[T]oggle Auto cppcheck [L]int' })

      -- =====================================================================
      -- Helper Utilities for Analysis Output (Scratch Splits & Quickfix)
      -- =====================================================================
      local function open_scratch(title, lines, ft)
        -- Reuse existing scratch window if one with the same title is already open
        for _, win in ipairs(vim.api.nvim_list_wins()) do
          local b = vim.api.nvim_win_get_buf(win)
          if vim.bo[b].buftype == 'nofile' and vim.fn.fnamemodify(vim.api.nvim_buf_get_name(b), ':t') == title then
            vim.api.nvim_set_current_win(win)
            vim.bo[b].modifiable = true
            vim.api.nvim_buf_set_lines(b, 0, -1, false, lines)
            vim.bo[b].modifiable = false
            vim.wo[win].list = false
            vim.wo[win].wrap = true
            vim.wo[win].breakindent = true
            return b, win
          end
        end
        vim.cmd 'vnew'
        local buf = vim.api.nvim_get_current_buf()
        local win = vim.api.nvim_get_current_win()
        vim.bo[buf].buftype = 'nofile'
        vim.bo[buf].bufhidden = 'wipe'
        vim.bo[buf].swapfile = false
        vim.bo[buf].modifiable = true
        pcall(vim.api.nvim_buf_set_name, buf, title)
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
        if ft then
          vim.bo[buf].filetype = ft
        end
        vim.bo[buf].modifiable = false
        vim.wo[win].list = false
        vim.wo[win].wrap = true
        vim.wo[win].breakindent = true
        vim.keymap.set('n', 'q', '<cmd>close<cr>', { buffer = buf, silent = true, desc = 'Close scratch window' })
        return buf, win
      end

      local function run_to_quickfix(title, cmd, efm)
        vim.notify('Running ' .. title .. '...', vim.log.levels.INFO)
        vim.system(cmd, { text = true }, function(res)
          vim.schedule(function()
            local output = ((res.stdout or '') .. '\n' .. (res.stderr or ''))
            local lines = vim.split(output, '\n', { trimempty = true })
            if #lines == 0 then
              vim.notify(title .. ': No issues found!', vim.log.levels.INFO)
              return
            end
            vim.fn.setqflist({}, ' ', {
              title = title,
              lines = lines,
              efm = efm,
            })
            local qf = vim.fn.getqflist()
            local valid = vim.tbl_filter(function(item)
              return item.valid == 1
            end, qf)
            if #valid > 0 then
              vim.fn.setqflist({}, 'r', { title = title, items = valid })
              vim.cmd 'Trouble qflist open'
              vim.notify(string.format('%s: %d finding(s)', title, #valid), vim.log.levels.WARN)
            elseif res.code == 0 then
              vim.notify(title .. ': No issues found!', vim.log.levels.INFO)
            else
              open_scratch(title .. ' Output', lines, 'text')
            end
          end)
        end)
      end

      -- Build clang-compatible compiler flags for a file (stripping NVCC-only flags on .cu/.cuh)
      local function build_clang_flags(file)
        local flags = get_project_flags(file)
        local args = { flags.std or '-std=c++20' }
        if file:match '%.cuh?$' then
          vim.list_extend(args, {
            '-x', 'cuda',
            '--cuda-path=' .. get_cuda_path(),
            '--cuda-gpu-arch=' .. get_cuda_arch(),
            '-I/usr/include',
            '-Wno-unknown-cuda-version',
          })
        end
        vim.list_extend(args, flags.includes)
        vim.list_extend(args, flags.defines)
        return args, flags
      end

      -- =====================================================================
      -- 1. Standalone clang-tidy on current file
      -- =====================================================================
      vim.api.nvim_create_user_command('ClangTidyFile', function()
        local file = vim.fn.expand '%:p'
        if file == '' then
          return
        end
        local cmd = { 'clang-tidy', file }
        local clang_args, flags = build_clang_flags(file)
        -- For CUDA files, bypass -p because compile_commands.json contains NVCC-only flags
        -- (--generate-code, -Xcompiler, -G, -forward-unknown-to-host-compiler) that clang-tidy rejects.
        if not file:match '%.cuh?$' and flags.cdb_path then
          table.insert(cmd, '-p')
          table.insert(cmd, vim.fs.dirname(flags.cdb_path))
        else
          table.insert(cmd, '--')
          vim.list_extend(cmd, clang_args)
          if not file:match '%.cuh?$' then
            vim.list_extend(cmd, { '-Wall', '-Wextra' })
          end
        end
        run_to_quickfix('clang-tidy', cmd, '%f:%l:%c: %t%*[^:]: %m')
      end, { desc = 'Run standalone clang-tidy on current file' })

      -- =====================================================================
      -- 2. Project-wide cppcheck (explicitly includes .cu CUDA files too)
      -- =====================================================================
      local function collect_project_sources(root)
        local sources = {}
        local skip_dirs = { build = true, ['.cache'] = true, ['.git'] = true, third_party = true, extern = true, external = true }
        local function walk(dir)
          for name, typ in vim.fs.dir(dir) do
            local full = dir .. '/' .. name
            if typ == 'directory' then
              if not skip_dirs[name] then
                walk(full)
              end
            elseif typ == 'file' then
              if name:match '%.cpp$' or name:match '%.cc$' or name:match '%.cxx$' or name:match '%.c$' or name:match '%.cu$' then
                table.insert(sources, full)
              end
            end
          end
        end
        walk(root)
        table.sort(sources)
        return sources
      end

      vim.api.nvim_create_user_command('CppcheckProject', function()
        local file = vim.fn.expand '%:p'
        local flags = get_project_flags(file)
        local root = flags.cdb_path and vim.fs.dirname(flags.cdb_path) or vim.fn.getcwd()
        local sources = collect_project_sources(root)
        local cmd = {
          'cppcheck',
          '--enable=warning,style,performance,portability',
          '--inconclusive',
          '--language=c++',
          '--std=c++20',
          '--inline-suppr',
          '--suppress=missingIncludeSystem',
          '--suppress=unmatchedSuppression',
          '--suppress=syntaxError',
          '--suppress=shiftTooManyBits',
          '--suppress=checkersReport',
          '--suppress=normalCheckLevelMaxBranches',
          '--template={file}:{line}:{column}: {severity}: [{id}] {message}',
        }
        for _, inc in ipairs(flags.includes) do
          if inc:match '^%-I' then
            table.insert(cmd, inc)
          end
        end
        for _, def in ipairs(flags.defines) do
          table.insert(cmd, def)
        end
        if #sources > 0 then
          vim.list_extend(cmd, sources)
        else
          vim.list_extend(cmd, { '-i', root .. '/build', '-i', root .. '/.cache', root })
        end
        run_to_quickfix('cppcheck', cmd, '%f:%l:%c: %t%*[^:]: %m')
      end, { desc = 'Run project-wide cppcheck static analysis' })

      -- =====================================================================
      -- 3. Clang Static Analyzer (path-sensitive interprocedural checks)
      -- =====================================================================
      vim.api.nvim_create_user_command('ClangStaticAnalyze', function()
        local file = vim.fn.expand '%:p'
        if file == '' then
          return
        end
        local clang_args = build_clang_flags(file)
        local cmd = {
          'clang++',
          '--analyze',
          '-fno-color-diagnostics',
          '-fmessage-length=0',
          '-Xanalyzer', '-analyzer-output=text',
          '-Xanalyzer', '-analyzer-checker=core,cplusplus,deadcode,unix,security,optin.performance',
        }
        vim.list_extend(cmd, clang_args)
        table.insert(cmd, file)
        table.insert(cmd, '-o')
        table.insert(cmd, '/tmp/nvim_clang_analyze.plist')
        run_to_quickfix('Clang Static Analyzer', cmd, '%f:%l:%c: %t%*[^:]: %m')
      end, { desc = 'Run Clang Static Analyzer on current file' })

      -- =====================================================================
      -- 4. Include-What-You-Use (header hygiene & faster compile times)
      -- =====================================================================
      vim.api.nvim_create_user_command('IwyuFile', function()
        local file = vim.fn.expand '%:p'
        if file == '' then
          return
        end
        local iwyu_bin = vim.fn.exepath 'include-what-you-use'
        if iwyu_bin == '' then
          iwyu_bin = vim.fn.exepath 'iwyu'
        end
        if iwyu_bin == '' then
          vim.notify('include-what-you-use not found in PATH', vim.log.levels.ERROR)
          return
        end
        local is_cuda = file:match '%.cuh?$' ~= nil
        local clang_args = build_clang_flags(file)
        local cmd = { iwyu_bin }
        vim.list_extend(cmd, clang_args)
        table.insert(cmd, file)
        vim.notify('Running Include-What-You-Use...', vim.log.levels.INFO)
        vim.system(cmd, { text = true }, function(res)
          vim.schedule(function()
            local raw = vim.split((res.stdout or '') .. '\n' .. (res.stderr or ''), '\n')
            local lines = {}
            for _, l in ipairs(raw) do
              local skip = is_cuda
                and (
                  l:match '^#include <__clang_cuda_'
                  or l:match '^#include <crt/host_defines%.h>'
                  or l:match '^#include <curand_mtgp32_kernel%.h>'
                  or l:match '^warning: CUDA version .* is only partially supported'
                )
              if not skip then
                table.insert(lines, l)
              end
            end
            while #lines > 0 and lines[1] == '' do
              table.remove(lines, 1)
            end
            if is_cuda then
              table.insert(lines, 1, 'Note: Clang internal CUDA wrapper headers are filtered; prefer <cuda_runtime.h> for CUDA APIs.')
              table.insert(lines, 2, '')
            end
            open_scratch('IWYU: ' .. vim.fn.fnamemodify(file, ':t'), lines, 'text')
          end)
        end)
      end, { desc = 'Run include-what-you-use on current file' })

      -- Helper to append extracted project -I / -isystem / -D / -std flags to nvcc
      local function append_nvcc_project_flags(cmd, file)
        local flags = get_project_flags(file)
        table.insert(cmd, flags.std or '-std=c++20')
        vim.list_extend(cmd, flags.includes)
        vim.list_extend(cmd, flags.defines)
      end

      local function demangle_symbol(sym, cache)
        if not sym or not sym:match '^_Z' then
          return nil
        end
        if cache[sym] ~= nil then
          return cache[sym] or nil
        end
        if vim.fn.executable 'c++filt' ~= 1 then
          cache[sym] = false
          return nil
        end
        local out = vim.fn.system { 'c++filt', sym }
        local demangled = vim.trim(out or '')
        if vim.v.shell_error == 0 and demangled ~= '' and demangled ~= sym then
          cache[sym] = demangled
          return demangled
        end
        cache[sym] = false
        return nil
      end

      -- =====================================================================
      -- 5. NVCC PTXAS Resource Usage & Register-Spill Inspector
      -- =====================================================================
      vim.api.nvim_create_user_command('CudaResourceUsage', function(opts)
        local file = vim.fn.expand '%:p'
        if not file:match '%.cu$' then
          vim.notify('Open a .cu file to inspect NVCC PTXAS resource usage', vim.log.levels.WARN)
          return
        end
        local arch = (opts.args ~= '' and opts.args) or get_cuda_arch()
        local tmp_obj = '/tmp/nvim_ptxas_check.o'
        local cmd = {
          'nvcc',
          '-arch=' .. arch,
          '-O3',
          '-lineinfo',
          '--ptxas-options=-v',
        }
        append_nvcc_project_flags(cmd, file)
        vim.list_extend(cmd, { '-c', file, '-o', tmp_obj })

        vim.notify('Inspecting PTXAS register/shared-mem/spill usage (' .. arch .. ')...', vim.log.levels.INFO)
        vim.system(cmd, { text = true }, function(res)
          vim.schedule(function()
            local header = {
              '=== NVCC PTXAS Resource & Register-Spill Report ===',
              'File : ' .. file,
              'Arch : ' .. arch .. '  (override with :CudaResourceUsage sm_89 or CUDA_ARCH env)',
              'Tip  : Watch for "lmem" / "spill stores" / "spill loads" and high register counts!',
              string.rep('-', 72),
            }
            local demangle_cache = {}
            local raw_body = vim.split((res.stderr or '') .. '\n' .. (res.stdout or ''), '\n', { trimempty = true })
            for _, line in ipairs(raw_body) do
              local sym = line:match "Compiling entry function '(_Z[%w_]+)'"
                or line:match 'Function properties for (_Z[%w_]+)'
              if sym then
                local demangled = demangle_symbol(sym, demangle_cache)
                if demangled then
                  table.insert(header, (line:gsub(sym, demangled, 1)))
                else
                  table.insert(header, line)
                end
              else
                table.insert(header, line)
              end
            end
            open_scratch('PTXAS Resources (' .. arch .. ')', header, 'text')
          end)
        end)
      end, { nargs = '?', desc = 'Inspect CUDA kernel registers, shared memory, and lmem spills via ptxas -v' })

      -- =====================================================================
      -- 6. PTX & SASS Disassembly Viewers (for Kernel Optimization)
      -- =====================================================================
      local ptx_loc_ns = vim.api.nvim_create_namespace 'cuda_ptx_loc'
      vim.api.nvim_set_hl(0, 'CudaPtxLocHighlight', { default = true, link = 'Visual' })

      local function normalize_path(p)
        return vim.fs.normalize(vim.fn.fnamemodify(p, ':p'))
      end

      local function get_source_lines_cached(cache, path)
        if cache[path] ~= nil then
          return cache[path]
        end
        for _, b in ipairs(vim.api.nvim_list_bufs()) do
          if vim.api.nvim_buf_is_loaded(b) then
            local name = vim.api.nvim_buf_get_name(b)
            if name ~= '' and normalize_path(name) == path then
              cache[path] = vim.api.nvim_buf_get_lines(b, 0, -1, false)
              return cache[path]
            end
          end
        end
        if vim.fn.filereadable(path) == 1 then
          cache[path] = vim.fn.readfile(path)
        else
          cache[path] = false
        end
        return cache[path]
      end

      local function pad_right(str, width)
        local pad = width - #str
        if pad < 2 then
          pad = 2
        end
        return str .. string.rep(' ', pad)
      end

      local function parse_ptx_instruction(trimmed)
        if trimmed == '' or trimmed:match '^//' or trimmed:match '^%.' or trimmed:match '^[%$%.%w_]+:$' then
          return nil, nil
        end
        -- Predicated instruction with operands: @%p1 bra $L__BB0_2;
        local pred, op, rest = trimmed:match '^(@!?%%[%w_]+)%s+([%w_%.]+)%s+(.+)$'
        if pred and op and rest then
          return pred .. ' ' .. op, rest
        end
        -- Normal instruction with operands: mov.u32 %r3, %ctaid.x;
        op, rest = trimmed:match '^([%w_%.]+)%s+(.+)$'
        if op and rest then
          return op, rest
        end
        return nil, nil
      end

      local function format_ptx_lines(raw_lines)
        local file_table = {}
        for _, line in ipairs(raw_lines) do
          local fid, path = line:match '^%s*%.file%s+(%d+)%s+"([^"]+)"'
          if fid and path then
            file_table[tonumber(fid)] = normalize_path(path)
          end
        end

        local source_cache = {}
        local demangle_cache = {}
        local out = {}
        local indent = '    '

        local function push_blank()
          if #out > 0 and out[#out] ~= '' then
            table.insert(out, '')
          end
        end

        local i = 1
        local n = #raw_lines
        while i <= n do
          local raw = raw_lines[i]
          local trimmed = vim.trim(raw)

          if trimmed == '' then
            push_blank()
            i = i + 1
          elseif trimmed == '{' then
            -- Scan ahead to matching '}' to align the entire kernel/function body consistently
            local close_idx = i
            local depth = 0
            for j = i, n do
              local t = vim.trim(raw_lines[j])
              if t == '{' then
                depth = depth + 1
              elseif t == '}' then
                depth = depth - 1
                if depth == 0 then
                  close_idx = j
                  break
                end
              end
            end

            local max_op = 14
            local max_dst = 0
            for j = i + 1, close_idx - 1 do
              local t = vim.trim(raw_lines[j])
              local reg_decl = t:match '^(%.reg%s+.-)%s+%%[%w_<>]+;$'
              if reg_decl then
                local clean_reg = reg_decl:gsub('%s+', ' ')
                max_op = math.max(max_op, #clean_reg)
              else
                local fid, lnum, col = t:match '^%.loc%s+(%d+)%s+(%d+)%s*(%d*)'
                if fid and lnum then
                  local loc_str = col ~= '' and string.format('.loc %s %s %s', fid, lnum, col)
                    or string.format('.loc %s %s', fid, lnum)
                  max_op = math.max(max_op, #loc_str)
                else
                  local op, rest = parse_ptx_instruction(t)
                  if op and rest then
                    max_op = math.max(max_op, #op)
                    local dst = rest:match '^(%%[%w_%.]+,)'
                    if dst then
                      max_dst = math.max(max_dst, #dst)
                    end
                  end
                end
              end
            end

            local op_col = math.min(max_op, 24) + 2
            local dst_col = math.min(max_dst, 7)

            table.insert(out, '{')
            for j = i + 1, close_idx - 1 do
              local t = vim.trim(raw_lines[j])
              if t == '' then
                local prev = out[#out] or ''
                if not prev:match '^%s*%.loc%s' then
                  push_blank()
                end
              elseif t:match '^[%$%.%w_]+:$' then
                if #out > 0 and out[#out] ~= '' and out[#out] ~= '{' then
                  table.insert(out, '')
                end
                table.insert(out, t)
              else
                local reg_decl, reg_name = t:match '^(%.reg%s+.-)%s+(%%[%w_<>]+;)$'
                if reg_decl and reg_name then
                  local clean_reg = reg_decl:gsub('%s+', ' ')
                  table.insert(out, indent .. pad_right(clean_reg, op_col) .. reg_name)
                else
                  local fid, lnum, col, extra = t:match '^%.loc%s+(%d+)%s+(%d+)%s*(%d*)(.*)$'
                  if fid and lnum then
                    local prev = out[#out] or ''
                    if prev ~= '' and prev ~= '{' and not prev:match '^[%$%.%w_]+:$' then
                      table.insert(out, '')
                    end
                    local loc_str = col ~= '' and string.format('.loc %s %s %s', fid, lnum, col)
                      or string.format('.loc %s %s', fid, lnum)
                    local clean_extra = vim.trim(extra or '')
                    if clean_extra ~= '' then
                      loc_str = loc_str .. ' ' .. clean_extra
                    end
                    local resolved = file_table[tonumber(fid)]
                    local comment = ''
                    if resolved then
                      local src_lines = get_source_lines_cached(source_cache, resolved)
                      local src_text = src_lines and src_lines[tonumber(lnum)]
                      if src_text then
                        local src_trimmed = vim.trim(src_text)
                        if src_trimmed ~= '' then
                          comment = string.format('// %s:%s  %s', vim.fn.fnamemodify(resolved, ':t'), lnum, src_trimmed)
                        end
                      end
                    end
                    if comment ~= '' then
                      table.insert(out, indent .. pad_right(loc_str, op_col) .. comment)
                    else
                      table.insert(out, indent .. loc_str)
                    end
                  else
                    local op, rest = parse_ptx_instruction(t)
                    if op and rest then
                      local clean_rest = rest:gsub('%s+', ' ')
                      if dst_col > 0 then
                        local dst, tail = clean_rest:match '^(%%[%w_%.]+,)%s+(.+)$'
                        if dst and tail then
                          local dst_pad = math.max(1, dst_col - #dst + 1)
                          clean_rest = dst .. string.rep(' ', dst_pad) .. tail
                        end
                      end
                      table.insert(out, indent .. pad_right(op, op_col) .. clean_rest)
                    else
                      table.insert(out, indent .. t:gsub('\t+', '    '))
                    end
                  end
                end
              end
            end

            if close_idx > i then
              -- Trim trailing blank line right before '}'
              if #out > 0 and out[#out] == '' then
                table.remove(out)
              end
              table.insert(out, '}')
            end
            i = close_idx + 1
          else
            -- Check for kernel/function signature and demangle C++ symbol as a header comment
            local entry_sym = trimmed:match '^%.visible%s+%.entry%s+([%w_]+)%s*%('
              or trimmed:match '^%.entry%s+([%w_]+)%s*%('
              or trimmed:match '^%.visible%s+%.func%s+.-([%w_]+)%s*%('
              or trimmed:match '^%.func%s+.-([%w_]+)%s*%('
            if entry_sym then
              local demangled = demangle_symbol(entry_sym, demangle_cache)
              if demangled then
                table.insert(out, '// ' .. demangled)
              end
              table.insert(out, (trimmed:gsub('%s+', ' ')))
              i = i + 1
            elseif trimmed:match '^%.param%s+' then
              -- Align contiguous .param lines in the entry signature
              local params = {}
              local max_ptype = 0
              local j = i
              while j <= n do
                local pt = vim.trim(raw_lines[j])
                local ptype, pname = pt:match '^(%.param%s+.-)%s+([%w_]+,?)$'
                if ptype and pname then
                  local clean_pt = ptype:gsub('%s+', ' ')
                  max_ptype = math.max(max_ptype, #clean_pt)
                  table.insert(params, { ptype = clean_pt, pname = pname })
                  j = j + 1
                else
                  break
                end
              end
              if #params > 0 then
                for _, p in ipairs(params) do
                  table.insert(out, indent .. pad_right(p.ptype, max_ptype + 2) .. p.pname)
                end
                i = j
              else
                table.insert(out, indent .. trimmed:gsub('%s+', ' '))
                i = i + 1
              end
            elseif trimmed:match '^%.file%s+' then
              local fid, rest = trimmed:match '^%.file%s+(%d+)%s+(.+)$'
              if fid and rest then
                table.insert(out, string.format('%s.file %-3s %s', indent, fid, rest))
              else
                table.insert(out, indent .. trimmed:gsub('%s+', ' '))
              end
              i = i + 1
            elseif trimmed:match '^//%s*%.globl%s+' then
              local sym = trimmed:match '^//%s*%.globl%s+([%w_]+)'
              table.insert(out, '// .globl ' .. (sym or ''))
              i = i + 1
            else
              table.insert(out, (raw:gsub('\t', '    '):gsub('%s+$', '')))
              i = i + 1
            end
          end
        end

        while #out > 0 and out[#out] == '' do
          table.remove(out)
        end
        return out
      end

      local function parse_ptx_loc(lines)
        local file_table = {}
        for _, line in ipairs(lines) do
          local fid, path = line:match '^%s*%.file%s+(%d+)%s+"([^"]+)"'
          if fid and path then
            file_table[tonumber(fid)] = normalize_path(path)
          end
        end

        local ptx_to_src = {}
        local src_to_ptx = {}
        local loc_directives = {}
        local current_loc = nil
        local current_block_has_insn = false
        local current_loc_lnum = nil

        local function record_src_line(loc, lnum)
          src_to_ptx[loc.file] = src_to_ptx[loc.file] or {}
          src_to_ptx[loc.file][loc.line] = src_to_ptx[loc.file][loc.line] or {}
          table.insert(src_to_ptx[loc.file][loc.line], lnum)
        end

        local function finalize_block()
          if current_loc and not current_block_has_insn and current_loc_lnum then
            record_src_line(current_loc, current_loc_lnum)
          end
        end

        for i, line in ipairs(lines) do
          local fid, lnum, col = line:match '^%s*%.loc%s+(%d+)%s+(%d+)%s*(%d*)'
          if fid and lnum then
            finalize_block()
            local resolved = file_table[tonumber(fid)]
            if resolved then
              current_loc = {
                file = resolved,
                line = tonumber(lnum),
                col = tonumber(col) or 0,
              }
              current_block_has_insn = false
              current_loc_lnum = i
              ptx_to_src[i] = current_loc
              table.insert(loc_directives, { ptx_lnum = i, loc = current_loc })
            else
              current_loc = nil
              current_loc_lnum = nil
            end
          elseif line:match '^%s*}' or line:match '^%s*%.file%s' or line:match '^%s*%.visible%s' or line:match '^%s*%.entry%s' or line:match '^%s*%.func%s' then
            finalize_block()
            current_loc = nil
            current_loc_lnum = nil
          elseif current_loc then
            if line:match '%S' and not line:match '^%s*//' then
              ptx_to_src[i] = current_loc
              if not line:match '^%s*[%$%.%w_]+:%s*$' then
                current_block_has_insn = true
                record_src_line(current_loc, i)
              end
            end
          end
        end
        finalize_block()

        return file_table, ptx_to_src, src_to_ptx, loc_directives
      end

      local function parse_sass_insn(trimmed)
        local addr, rest = trimmed:match '^(/%*[%da-fA-F]+%*/)%s*(.+)$'
        if not addr or not rest then
          return nil
        end
        local dual = ''
        local after_dual = rest:match '^{%s*(.+)$'
        if after_dual then
          dual = '{'
          rest = after_dual
        end
        local pred = ''
        local p, after_pred = rest:match '^(@!?P%d+)%s+(.+)$'
        if p and after_pred then
          pred = p
          rest = after_pred
        end
        local op, operands = rest:match '^([%w_%.]+)%s+(.+)$'
        if not op or operands == ';' or operands == '}' then
          op = rest:gsub('%s+', ' ')
          operands = ''
        end
        operands = operands:gsub('%s+}', ' }'):gsub('%s+;', ' ;')
        return {
          addr = addr,
          dual = dual,
          pred = pred,
          op = op,
          operands = operands,
        }
      end

      local function format_sass_lines(raw_lines)
        local source_cache = {}
        local demangle_cache = {}
        local indent = '    '

        local max_op = 12
        for _, line in ipairs(raw_lines) do
          local insn = parse_sass_insn(vim.trim(line))
          if insn and insn.operands ~= '' then
            max_op = math.max(max_op, #insn.op)
          end
        end
        local op_col = math.min(max_op, 18) + 2

        local out = {}
        local function push_blank()
          if #out > 0 and out[#out] ~= '' then
            table.insert(out, '')
          end
        end

        for _, raw in ipairs(raw_lines) do
          local t = vim.trim(raw)
          if t == '' then
            push_blank()
          else
            local src_file, src_lnum = t:match '^//##%s*File%s+"([^"]+)",%s*line%s+(%d+)'
            if src_file and src_lnum then
              local prev = out[#out] or ''
              if prev ~= '' and not prev:match ':$' then
                table.insert(out, '')
              end
              local resolved = normalize_path(src_file)
              local src_lines = get_source_lines_cached(source_cache, resolved)
              local src_text = src_lines and src_lines[tonumber(src_lnum)]
              local suffix = ''
              if src_text then
                local st = vim.trim(src_text)
                if st ~= '' then
                  suffix = '  |  ' .. st
                end
              end
              table.insert(out, indent .. string.format('//## File "%s", line %s%s', src_file, src_lnum, suffix))
            else
              local insn = parse_sass_insn(t)
              if insn then
                local prefix = ''
                if insn.dual ~= '' and insn.pred ~= '' then
                  prefix = insn.dual .. ' ' .. insn.pred
                elseif insn.dual ~= '' then
                  prefix = insn.dual
                elseif insn.pred ~= '' then
                  prefix = insn.pred
                end
                local prefix_col = string.format('%-6s', prefix)
                if insn.operands ~= '' then
                  table.insert(out, indent .. insn.addr .. '  ' .. prefix_col .. pad_right(insn.op, op_col) .. insn.operands)
                else
                  table.insert(out, indent .. insn.addr .. '  ' .. prefix_col .. insn.op)
                end
              else
                local label_sym = t:match '^(_Z[%w_]+):$'
                if label_sym then
                  local demangled = demangle_symbol(label_sym, demangle_cache)
                  if demangled then
                    push_blank()
                    table.insert(out, '// ' .. demangled)
                  end
                  table.insert(out, t)
                else
                  table.insert(out, (raw:gsub('\t', '    '):gsub('%s+$', '')))
                end
              end
            end
          end
        end

        while #out > 0 and out[#out] == '' do
          table.remove(out)
        end
        return out
      end

      local function parse_sass_loc(lines)
        local sass_to_src = {}
        local src_to_sass = {}
        local current_loc = nil

        local function record_src_line(loc, lnum)
          src_to_sass[loc.file] = src_to_sass[loc.file] or {}
          src_to_sass[loc.file][loc.line] = src_to_sass[loc.file][loc.line] or {}
          table.insert(src_to_sass[loc.file][loc.line], lnum)
        end

        for i, line in ipairs(lines) do
          local src_file, src_lnum = line:match '^%s*//##%s*File%s+"([^"]+)",%s*line%s+(%d+)'
          if src_file and src_lnum then
            current_loc = {
              file = normalize_path(src_file),
              line = tonumber(src_lnum),
              col = 0,
            }
            sass_to_src[i] = current_loc
          elseif line:match '^%s*%.section%s' or line:match '^//%-%-%-%-%-' then
            current_loc = nil
          elseif current_loc and line:match '^%s*/%*[%da-fA-F]+%*/' then
            sass_to_src[i] = current_loc
            record_src_line(current_loc, i)
          end
        end

        return nil, sass_to_src, src_to_sass
      end

      local function attach_disasm_loc(ptx_buf, ptx_win, src_win, lines, parser)
        if vim.api.nvim_win_is_valid(ptx_win) then
          vim.wo[ptx_win].list = false
          vim.wo[ptx_win].wrap = true
          vim.wo[ptx_win].breakindent = true
        end

        vim.api.nvim_buf_clear_namespace(ptx_buf, ptx_loc_ns, 0, -1)

        local _, ptx_to_src, src_to_ptx = (parser or parse_ptx_loc)(lines)

        local function clear_highlights()
          for _, b in ipairs(vim.api.nvim_list_bufs()) do
            if vim.api.nvim_buf_is_loaded(b) then
              vim.api.nvim_buf_clear_namespace(b, ptx_loc_ns, 0, -1)
            end
          end
        end

        local function highlight_line(buf, lnum)
          if not vim.api.nvim_buf_is_valid(buf) then
            return
          end
          local line_count = vim.api.nvim_buf_line_count(buf)
          if lnum < 1 or lnum > line_count then
            return
          end
          pcall(vim.api.nvim_buf_set_extmark, buf, ptx_loc_ns, lnum - 1, 0, {
            line_hl_group = 'CudaPtxLocHighlight',
          })
        end

        local function find_buf_for_file(path)
          for _, b in ipairs(vim.api.nvim_list_bufs()) do
            if vim.api.nvim_buf_is_loaded(b) then
              local name = vim.api.nvim_buf_get_name(b)
              if name ~= '' and normalize_path(name) == path then
                return b
              end
            end
          end
          return nil
        end

        local function find_loc_at_or_above(lnum)
          for i = lnum, 1, -1 do
            if ptx_to_src[i] then
              return ptx_to_src[i]
            end
            local text = lines[i] or ''
            if text:match '^%s*}' or text:match '^%s*%.entry%s' or text:match '^%s*%.func%s' then
              break
            end
          end
          return nil
        end

        local function sync_from_ptx()
          clear_highlights()
          if not vim.api.nvim_buf_is_valid(ptx_buf) then
            return
          end
          local cur_lnum = vim.api.nvim_win_get_cursor(0)[1]
          local loc = ptx_to_src[cur_lnum]
          if not loc then
            return
          end
          local target_buf = find_buf_for_file(loc.file)
          if target_buf then
            highlight_line(target_buf, loc.line)
          end
          local sibling_lines = src_to_ptx[loc.file] and src_to_ptx[loc.file][loc.line]
          if sibling_lines then
            for _, ptx_lnum in ipairs(sibling_lines) do
              highlight_line(ptx_buf, ptx_lnum)
            end
          end
        end

        local function sync_from_source(buf)
          if not vim.api.nvim_buf_is_valid(ptx_buf) then
            return
          end
          local name = vim.api.nvim_buf_get_name(buf)
          if name == '' then
            return
          end
          local path = normalize_path(name)
          local file_map = src_to_ptx[path]
          if not file_map then
            return
          end
          clear_highlights()
          local cur_lnum = vim.api.nvim_win_get_cursor(0)[1]
          local ptx_lines = file_map[cur_lnum]
          if not ptx_lines or #ptx_lines == 0 then
            return
          end
          for _, ptx_lnum in ipairs(ptx_lines) do
            highlight_line(ptx_buf, ptx_lnum)
          end
          -- Gently scroll the PTX window if the matching instruction is off-screen
          for _, w in ipairs(vim.api.nvim_list_wins()) do
            if vim.api.nvim_win_get_buf(w) == ptx_buf then
              local top = vim.fn.line('w0', w)
              local bot = vim.fn.line('w$', w)
              if ptx_lines[1] < top or ptx_lines[1] > bot then
                pcall(vim.api.nvim_win_set_cursor, w, { ptx_lines[1], 0 })
              end
              break
            end
          end
        end

        local function jump_to_source()
          local cur_lnum = vim.api.nvim_win_get_cursor(0)[1]
          local loc = find_loc_at_or_above(cur_lnum)
          if not loc then
            vim.notify('No .loc mapping for this PTX line', vim.log.levels.INFO)
            return
          end

          -- Prefer a window already showing the target file, otherwise reuse the source window
          local target_win = nil
          for _, w in ipairs(vim.api.nvim_list_wins()) do
            local b = vim.api.nvim_win_get_buf(w)
            if b ~= ptx_buf then
              local name = vim.api.nvim_buf_get_name(b)
              if name ~= '' and normalize_path(name) == loc.file then
                target_win = w
                break
              end
            end
          end
          if not target_win and src_win and vim.api.nvim_win_is_valid(src_win) and vim.api.nvim_win_get_buf(src_win) ~= ptx_buf then
            target_win = src_win
          end
          if target_win then
            vim.api.nvim_set_current_win(target_win)
          else
            vim.cmd 'wincmd p'
          end

          local cur_name = vim.api.nvim_buf_get_name(0)
          if cur_name == '' or normalize_path(cur_name) ~= loc.file then
            vim.cmd('edit ' .. vim.fn.fnameescape(loc.file))
          end
          local line_count = vim.api.nvim_buf_line_count(0)
          local target_line = math.min(math.max(1, loc.line), line_count)
          local target_col = math.max(0, (loc.col or 1) - 1)
          pcall(vim.api.nvim_win_set_cursor, 0, { target_line, target_col })
          vim.cmd 'normal! zz'
        end

        vim.keymap.set('n', '<CR>', jump_to_source, { buffer = ptx_buf, silent = true, desc = 'Jump to CUDA source (.loc)' })
        vim.keymap.set('n', 'gd', jump_to_source, { buffer = ptx_buf, silent = true, desc = 'Jump to CUDA source (.loc)' })

        local group = vim.api.nvim_create_augroup('CudaPtxLocSync_' .. ptx_buf, { clear = true })
        vim.api.nvim_create_autocmd({ 'CursorMoved', 'BufEnter' }, {
          group = group,
          buffer = ptx_buf,
          callback = sync_from_ptx,
        })
        vim.api.nvim_create_autocmd({ 'CursorMoved', 'BufEnter' }, {
          group = group,
          callback = function(ev)
            if ev.buf ~= ptx_buf then
              sync_from_source(ev.buf)
            end
          end,
        })
        vim.api.nvim_create_autocmd('BufWipeout', {
          group = group,
          buffer = ptx_buf,
          callback = function()
            clear_highlights()
            pcall(vim.api.nvim_del_augroup_by_id, group)
          end,
        })

        sync_from_ptx()
      end

      vim.api.nvim_create_user_command('CudaViewPtx', function(opts)
        local file = vim.fn.expand '%:p'
        if not file:match '%.cu$' then
          vim.notify('Open a .cu file to compile and inspect PTX', vim.log.levels.WARN)
          return
        end
        local src_win = vim.api.nvim_get_current_win()
        local arch = (opts.args ~= '' and opts.args) or get_cuda_arch()
        local tmp_ptx = '/tmp/nvim_kernel.ptx'
        local cmd = { 'nvcc', '-arch=' .. arch, '-O3', '-lineinfo', '--ptx' }
        append_nvcc_project_flags(cmd, file)
        vim.list_extend(cmd, { file, '-o', tmp_ptx })

        vim.notify('Compiling PTX (' .. arch .. ')...', vim.log.levels.INFO)
        vim.system(cmd, { text = true }, function(res)
          vim.schedule(function()
            if res.code ~= 0 then
              local err = vim.split((res.stderr or '') .. '\n' .. (res.stdout or ''), '\n')
              open_scratch('PTX Compile Error', err, 'text')
              return
            end
            local lines = format_ptx_lines(vim.fn.readfile(tmp_ptx))
            local ptx_buf, ptx_win = open_scratch('PTX (' .. arch .. '): ' .. vim.fn.fnamemodify(file, ':t'), lines, 'asm')
            attach_disasm_loc(ptx_buf, ptx_win, src_win, lines, parse_ptx_loc)
          end)
        end)
      end, { nargs = '?', desc = 'Compile current .cu to PTX and inspect in split' })

      vim.api.nvim_create_user_command('CudaViewSass', function(opts)
        local file = vim.fn.expand '%:p'
        if not file:match '%.cu$' then
          vim.notify('Open a .cu file to compile and inspect SASS', vim.log.levels.WARN)
          return
        end
        local src_win = vim.api.nvim_get_current_win()
        local arch = (opts.args ~= '' and opts.args) or get_cuda_arch()
        local tmp_cubin = '/tmp/nvim_kernel.cubin'
        local cmd = { 'nvcc', '-arch=' .. arch, '-O3', '-lineinfo', '-cubin' }
        append_nvcc_project_flags(cmd, file)
        vim.list_extend(cmd, { file, '-o', tmp_cubin })

        vim.notify('Compiling cubin & dumping SASS (' .. arch .. ')...', vim.log.levels.INFO)
        vim.system(cmd, { text = true }, function(res)
          if res.code ~= 0 then
            vim.schedule(function()
              local err = vim.split((res.stderr or '') .. '\n' .. (res.stdout or ''), '\n')
              open_scratch('SASS Compile Error', err, 'text')
            end)
            return
          end
          vim.system({ 'nvdisasm', '--print-line-info-inline', '--print-code', tmp_cubin }, { text = true }, function(dump)
            vim.schedule(function()
              local raw_lines = vim.split((dump.stdout or '') .. '\n' .. (dump.stderr or ''), '\n')
              local lines = format_sass_lines(raw_lines)
              local sass_buf, sass_win = open_scratch('SASS (' .. arch .. '): ' .. vim.fn.fnamemodify(file, ':t'), lines, 'asm')
              attach_disasm_loc(sass_buf, sass_win, src_win, lines, parse_sass_loc)
            end)
          end)
        end)
      end, { nargs = '?', desc = 'Compile current .cu to cubin and view SASS disassembly' })

      -- =====================================================================
      -- 6b. Host C++ Assembly & SIMD/Vectorization Viewer (Godbolt-style .loc sync)
      -- =====================================================================
      local function parse_cpp_asm_loc(lines)
        local file_table = {}
        for _, line in ipairs(lines) do
          local fid, path = line:match '^%s*%.file%s+(%d+)%s+"([^"]+)"'
          if fid and path then
            file_table[tonumber(fid)] = normalize_path(path)
          else
            local fid2, dir2, name2 = line:match '^%s*%.file%s+(%d+)%s+"([^"]+)"%s+"([^"]+)"'
            if fid2 and dir2 and name2 then
              file_table[tonumber(fid2)] = normalize_path(dir2 .. '/' .. name2)
            end
          end
        end

        local asm_to_src = {}
        local src_to_asm = {}
        local current_loc = nil

        local function record_src(loc, lnum)
          src_to_asm[loc.file] = src_to_asm[loc.file] or {}
          src_to_asm[loc.file][loc.line] = src_to_asm[loc.file][loc.line] or {}
          table.insert(src_to_asm[loc.file][loc.line], lnum)
        end

        for i, line in ipairs(lines) do
          local fid, lnum, col = line:match '^%s*%.loc%s+(%d+)%s+(%d+)%s*(%d*)'
          if fid and lnum then
            local resolved = file_table[tonumber(fid)]
            if resolved then
              current_loc = { file = resolved, line = tonumber(lnum), col = tonumber(col) or 0 }
              asm_to_src[i] = current_loc
            else
              current_loc = nil
            end
          elseif line:match '^%s*%.cfi_endproc' or line:match '^%s*%.section%s' then
            current_loc = nil
          elseif current_loc and line:match '%S' and not line:match '^%s*[#%.]' and not line:match '^%s*[%w_%.]+:$' then
            asm_to_src[i] = current_loc
            record_src(current_loc, i)
          end
        end
        return file_table, asm_to_src, src_to_asm
      end

      local function format_cpp_asm_lines(raw_lines)
        local demangle_cache = {}
        local out = {}
        for _, raw in ipairs(raw_lines) do
          local t = vim.trim(raw)
          -- Strip noisy DWARF / CFI / metadata directives while keeping .file/.loc and instructions
          local skip = t:match '^%.cfi_'
            or t:match '^%.p2align'
            or t:match '^%.addrsig'
            or t:match '^%.ident'
            or t:match '^%.size'
            or t:match '^%.type'
            or t:match '^%.Lfunc_'
            or t:match '^%.Ltmp'
            or t:match '^%.Ldebug_'
            or t:match '^%.section%s+%.debug'
            or t:match '^%.byte%s'
            or t:match '^%.short%s'
            or t:match '^%.long%s'
            or t:match '^%.quad%s'
            or t:match '^%.asciz%s'
          if not skip then
            local sym = t:match '^(_Z[%w_]+):'
            if sym then
              local demangled = demangle_symbol(sym, demangle_cache)
              if demangled then
                if #out > 0 and out[#out] ~= '' then
                  table.insert(out, '')
                end
                table.insert(out, '# ' .. demangled)
              end
              table.insert(out, t)
            else
              table.insert(out, (raw:gsub('\t', '    '):gsub('%s+$', '')))
            end
          end
        end
        return out
      end

      vim.api.nvim_create_user_command('CppViewAsm', function(opts)
        local file = vim.fn.expand '%:p'
        if not (file:match '%.cpp$' or file:match '%.cc$' or file:match '%.cxx$' or file:match '%.c$') then
          vim.notify('Open a C/C++ source file (.cpp/.cc/.cxx/.c) to inspect host assembly', vim.log.levels.WARN)
          return
        end
        local src_win = vim.api.nvim_get_current_win()
        local opt_flag = (opts.args ~= '' and opts.args) or '-O3'
        local compiler = vim.fn.executable 'clang++' == 1 and 'clang++' or 'g++'
        local tmp_asm = '/tmp/nvim_host_cpp.s'
        local clang_args = build_clang_flags(file)
        local cmd = {
          compiler,
          opt_flag,
          '-march=native',
          '-g',
          '-S',
          '-masm=intel',
          '-fno-asynchronous-unwind-tables',
          '-fno-exceptions',
        }
        vim.list_extend(cmd, clang_args)
        vim.list_extend(cmd, { file, '-o', tmp_asm })

        vim.notify('Compiling host C++ assembly (' .. compiler .. ' ' .. opt_flag .. ' -march=native)...', vim.log.levels.INFO)
        vim.system(cmd, { text = true }, function(res)
          vim.schedule(function()
            if res.code ~= 0 then
              local err = vim.split((res.stderr or '') .. '\n' .. (res.stdout or ''), '\n')
              open_scratch('C++ ASM Compile Error', err, 'text')
              return
            end
            local lines = format_cpp_asm_lines(vim.fn.readfile(tmp_asm))
            local asm_buf, asm_win = open_scratch('ASM (' .. opt_flag .. '): ' .. vim.fn.fnamemodify(file, ':t'), lines, 'asm')
            attach_disasm_loc(asm_buf, asm_win, src_win, lines, parse_cpp_asm_loc)
          end)
        end)
      end, { nargs = '?', desc = 'Compile current C/C++ file to Intel assembly (-O3 -march=native) with Godbolt line sync' })

      -- =====================================================================
      -- 7. NVIDIA compute-sanitizer & Host/GPU Profiling Suite (perf, valgrind, nsys, ncu)
      -- =====================================================================
      local last_sanitizer_bin = nil

      local function is_elf_binary(path)
        local fd = vim.uv.fs_open(path, 'r', 438)
        if not fd then
          return false
        end
        local magic = vim.uv.fs_read(fd, 4, 0)
        vim.uv.fs_close(fd)
        return magic == '\127ELF'
      end

      local function find_default_binary()
        local cwd = vim.fn.getcwd()
        local dirs = {
          cwd .. '/build/debug',
          cwd .. '/build/relwithdebinfo',
          cwd .. '/build/release',
          cwd .. '/build/asan',
          cwd .. '/build',
          cwd,
        }
        local best_path, best_mtime = nil, -1
        for _, dir in ipairs(dirs) do
          if vim.fn.isdirectory(dir) == 1 then
            for name, typ in vim.fs.dir(dir) do
              if typ == 'file' and not name:match '%.[oa]$' and not name:match '%.so' and not name:match '%.txt$' and not name:match '%.json$' and not name:match '%.ninja$' and not name:match '^%.' then
                local full = dir .. '/' .. name
                local st = vim.uv.fs_stat(full)
                if st and bit.band(st.mode, 73) ~= 0 and is_elf_binary(full) then
                  local mtime = st.mtime and st.mtime.sec or 0
                  if mtime > best_mtime then
                    best_mtime = mtime
                    best_path = full
                  end
                end
              end
            end
          end
        end
        return best_path or (cwd .. '/')
      end

      local function run_compute_sanitizer(tool, explicit_bin, explicit_args)
        if vim.fn.executable 'compute-sanitizer' ~= 1 then
          vim.notify('compute-sanitizer not found in PATH', vim.log.levels.ERROR)
          return
        end
        local bin = explicit_bin
        local args = explicit_args or ''
        if not bin or bin == '' then
          local default_bin = last_sanitizer_bin or find_default_binary()
          bin = vim.fn.input('Binary for compute-sanitizer (' .. tool .. '): ', default_bin, 'file')
          if not bin or bin == '' then
            return
          end
          args = vim.fn.input('Binary arguments (optional): ') or ''
        end
        last_sanitizer_bin = bin
        local cmd = string.format(
          'compute-sanitizer --tool %s --show-backtrace=yes %s %s',
          tool,
          vim.fn.shellescape(bin),
          args
        )
        vim.cmd('botright 16split | terminal ' .. cmd)
      end

      vim.api.nvim_create_user_command('CudaSanitizer', function(opts)
        local fargs = opts.fargs or {}
        local tool = fargs[1] or 'memcheck'
        local bin = fargs[2]
        local extra_args = #fargs > 2 and table.concat(vim.list_slice(fargs, 3), ' ') or ''
        run_compute_sanitizer(tool, bin, extra_args)
      end, {
        nargs = '*',
        complete = function(arg_lead, cmdline)
          local parts = vim.split(cmdline, '%s+', { trimempty = true })
          if #parts <= 2 then
            return vim.tbl_filter(function(t)
              return vim.startswith(t, arg_lead)
            end, { 'memcheck', 'racecheck', 'initcheck', 'synccheck' })
          end
          return vim.fn.getcompletion(arg_lead, 'file')
        end,
        desc = 'Run NVIDIA compute-sanitizer (memcheck|racecheck|initcheck|synccheck [bin] [args...])',
      })

      -- =====================================================================
      -- 7b. Host & GPU Profilers (perf, valgrind, NVIDIA nsys & ncu)
      -- =====================================================================
      local function prompt_profile_binary(label, explicit_bin, explicit_args)
        local bin = explicit_bin
        local args = explicit_args or ''
        if not bin or bin == '' then
          local default_bin = last_sanitizer_bin or find_default_binary()
          bin = vim.fn.input('Binary for ' .. label .. ': ', default_bin, 'file')
          if not bin or bin == '' then
            return nil, nil
          end
          args = vim.fn.input('Binary arguments (optional): ') or ''
        end
        last_sanitizer_bin = bin
        return bin, args
      end

      vim.api.nvim_create_user_command('ProfilePerf', function(opts)
        if vim.fn.executable 'perf' ~= 1 then
          vim.notify('perf not found in PATH', vim.log.levels.ERROR)
          return
        end
        local fargs = opts.fargs or {}
        local bin, extra = prompt_profile_binary('perf stat -d', fargs[1], #fargs > 1 and table.concat(vim.list_slice(fargs, 2), ' ') or '')
        if not bin then
          return
        end
        local cmd = string.format('perf stat -d %s %s', vim.fn.shellescape(bin), extra)
        vim.cmd('botright 16split | terminal ' .. cmd)
      end, { nargs = '*', complete = 'file', desc = 'Profile binary CPU counters (IPC, cache/branch misses) via perf stat -d' })

      vim.api.nvim_create_user_command('ProfileValgrind', function(opts)
        if vim.fn.executable 'valgrind' ~= 1 then
          vim.notify('valgrind not found in PATH', vim.log.levels.ERROR)
          return
        end
        local fargs = opts.fargs or {}
        local tools = { memcheck = true, cachegrind = true, callgrind = true, massif = true, helgrind = true }
        local tool = 'memcheck'
        local bin_idx = 1
        if fargs[1] and tools[fargs[1]] then
          tool = fargs[1]
          bin_idx = 2
        end
        local bin, extra = prompt_profile_binary(
          'valgrind --tool=' .. tool,
          fargs[bin_idx],
          #fargs > bin_idx and table.concat(vim.list_slice(fargs, bin_idx + 1), ' ') or ''
        )
        if not bin then
          return
        end
        local flags = (tool == 'memcheck') and '--leak-check=full --show-leak-kinds=all --track-origins=yes' or ''
        local cmd = string.format('valgrind --tool=%s %s %s %s', tool, flags, vim.fn.shellescape(bin), extra)
        vim.cmd('botright 18split | terminal ' .. cmd)
      end, { nargs = '*', complete = 'file', desc = 'Run Valgrind (memcheck|cachegrind|callgrind|massif) on binary' })

      vim.api.nvim_create_user_command('CudaProfileNsys', function(opts)
        if vim.fn.executable 'nsys' ~= 1 then
          vim.notify('NVIDIA Nsight Systems (nsys) not found in PATH — install nsight-systems or run on a CUDA toolkit node', vim.log.levels.WARN)
          return
        end
        local fargs = opts.fargs or {}
        local bin, extra = prompt_profile_binary('nsys profile --stats=true', fargs[1], #fargs > 1 and table.concat(vim.list_slice(fargs, 2), ' ') or '')
        if not bin then
          return
        end
        local cmd = string.format('nsys profile --stats=true --force-overwrite=true -o /tmp/nvim_nsys_report %s %s', vim.fn.shellescape(bin), extra)
        vim.cmd('botright 18split | terminal ' .. cmd)
      end, { nargs = '*', complete = 'file', desc = 'Profile GPU + CPU timeline & kernel summary via NVIDIA Nsight Systems (nsys)' })

      vim.api.nvim_create_user_command('CudaProfileNcu', function(opts)
        if vim.fn.executable 'ncu' ~= 1 then
          vim.notify('NVIDIA Nsight Compute (ncu) not found in PATH — install nsight-compute or run on a CUDA toolkit node', vim.log.levels.WARN)
          return
        end
        local fargs = opts.fargs or {}
        local bin, extra = prompt_profile_binary('ncu --set basic', fargs[1], #fargs > 1 and table.concat(vim.list_slice(fargs, 2), ' ') or '')
        if not bin then
          return
        end
        local cmd = string.format('ncu --set basic %s %s', vim.fn.shellescape(bin), extra)
        vim.cmd('botright 18split | terminal ' .. cmd)
      end, { nargs = '*', complete = 'file', desc = 'Profile CUDA kernel roofline/occupancy via NVIDIA Nsight Compute (ncu)' })

      -- =====================================================================
      -- 8. Bear compile_commands.json Generator (for Make / custom builds)
      -- =====================================================================
      vim.api.nvim_create_user_command('BearGenerate', function(opts)
        if vim.fn.executable 'bear' ~= 1 then
          vim.notify('bear not found in PATH', vim.log.levels.ERROR)
          return
        end
        local default_cmd = (vim.fn.filereadable 'Makefile' == 1 or vim.fn.filereadable 'makefile' == 1)
            and 'make -B -j'
          or 'cmake --build build -j'
        local build_cmd = opts.args ~= '' and opts.args or vim.fn.input('Build command for bear: ', default_cmd)
        if build_cmd == '' then
          return
        end
        vim.cmd('botright 14split | terminal bear -- ' .. build_cmd)
      end, { nargs = '*', desc = 'Generate compile_commands.json using bear' })

      -- =====================================================================
      -- Keymaps under <leader>a (Analysis & CUDA Tools)
      -- =====================================================================
      vim.keymap.set('n', '<leader>at', '<cmd>ClangTidyFile<cr>', { desc = '[A]nalysis: clang-[T]idy current file' })
      vim.keymap.set('n', '<leader>ac', '<cmd>CppcheckProject<cr>', { desc = '[A]nalysis: [C]ppcheck project' })
      vim.keymap.set('n', '<leader>as', '<cmd>ClangStaticAnalyze<cr>', { desc = '[A]nalysis: Clang [S]tatic Analyzer' })
      vim.keymap.set('n', '<leader>ai', '<cmd>IwyuFile<cr>', { desc = '[A]nalysis: [I]nclude-What-You-Use' })
      vim.keymap.set('n', '<leader>ap', '<cmd>CudaResourceUsage<cr>', { desc = '[A]nalysis CUDA: [P]TXAS regs & lmem spills' })
      vim.keymap.set('n', '<leader>aP', '<cmd>CudaViewPtx<cr>', { desc = '[A]nalysis CUDA: View [P]TX assembly' })
      vim.keymap.set('n', '<leader>aS', '<cmd>CudaViewSass<cr>', { desc = '[A]nalysis CUDA: View [S]ASS disassembly' })
      vim.keymap.set('n', '<leader>aA', '<cmd>CppViewAsm<cr>', { desc = '[A]nalysis C++: View Host [A]ssembly (Intel -O3)' })
      vim.keymap.set('n', '<leader>aF', '<cmd>ProfilePerf<cr>', { desc = '[A]nalysis: CPU Per[F] Counters (perf stat)' })
      vim.keymap.set('n', '<leader>aV', '<cmd>ProfileValgrind<cr>', { desc = '[A]nalysis: [V]algrind Memcheck / Leak Check' })
      vim.keymap.set('n', '<leader>aN', '<cmd>CudaProfileNsys<cr>', { desc = '[A]nalysis CUDA: [N]sight Systems (nsys)' })
      vim.keymap.set('n', '<leader>aC', '<cmd>CudaProfileNcu<cr>', { desc = '[A]nalysis CUDA: Nsight [C]ompute (ncu)' })
      vim.keymap.set('n', '<leader>am', '<cmd>CudaSanitizer memcheck<cr>', { desc = '[A]nalysis CUDA: compute-sanitizer [m]emcheck' })
      vim.keymap.set('n', '<leader>ar', '<cmd>CudaSanitizer racecheck<cr>', { desc = '[A]nalysis CUDA: compute-sanitizer [r]acecheck' })
      vim.keymap.set('n', '<leader>au', '<cmd>CudaSanitizer initcheck<cr>', { desc = '[A]nalysis CUDA: compute-sanitizer initcheck ([u]ninit)' })
      vim.keymap.set('n', '<leader>ay', '<cmd>CudaSanitizer synccheck<cr>', { desc = '[A]nalysis CUDA: compute-sanitizer s[y]nccheck' })
      vim.keymap.set('n', '<leader>ab', '<cmd>BearGenerate<cr>', { desc = '[A]nalysis: Generate compile_commands via [B]ear' })
    end,
  },
}
