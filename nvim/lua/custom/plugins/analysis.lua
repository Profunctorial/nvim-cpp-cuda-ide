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

      -- Configure cppcheck for C/C++ and a CUDA-aware variant for .cu/.cuh
      local cppcheck = lint.linters.cppcheck
      cppcheck.args = {
        '--enable=warning,style,performance,portability',
        '--inconclusive',
        '--language=c++',
        '--std=c++20',
        '--inline-suppr',
        '--suppress=missingIncludeSystem',
        '--suppress=unmatchedSuppression',
        '--template={file}:{line}:{column}: [{id}] {severity}: {message}',
        function()
          return vim.api.nvim_buf_get_name(0)
        end,
      }

      -- CUDA files use <<<grid, block>>> launch syntax which cppcheck can misread as bit-shifts
      local cppcheck_cuda = vim.deepcopy(cppcheck)
      cppcheck_cuda.args = {
        '--enable=warning,style,performance,portability',
        '--inconclusive',
        '--language=c++',
        '--std=c++20',
        '--inline-suppr',
        '--suppress=missingIncludeSystem',
        '--suppress=unmatchedSuppression',
        '--suppress=syntaxError',
        '--suppress=shiftTooManyBits',
        '--template={file}:{line}:{column}: [{id}] {severity}: {message}',
        function()
          return vim.api.nvim_buf_get_name(0)
        end,
      }
      lint.linters.cppcheck_cuda = cppcheck_cuda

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
        vim.cmd 'vnew'
        local buf = vim.api.nvim_get_current_buf()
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
        vim.keymap.set('n', 'q', '<cmd>close<cr>', { buffer = buf, silent = true, desc = 'Close scratch window' })
      end

      local function find_compile_commands()
        local found = vim.fs.find('compile_commands.json', {
          upward = true,
          path = vim.fn.expand '%:p:h',
        })
        return found[1]
      end

      -- Detect CUDA installation path (/usr/local/cuda on NVIDIA official, /usr/lib/cuda on Debian/Ubuntu apt)
      local function get_cuda_path()
        for _, candidate in ipairs { vim.env.CUDA_HOME, vim.env.CUDA_PATH, '/usr/local/cuda', '/usr/lib/cuda' } do
          if candidate and candidate ~= '' and vim.fn.isdirectory(candidate) == 1 then
            return candidate
          end
        end
        return '/usr/local/cuda'
      end

      -- Detect GPU compute capability once (falls back to sm_80 / CUDA_ARCH env var)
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
              vim.cmd 'Trouble qflist open'
              vim.notify(string.format('%s: %d finding(s)', title, #valid), vim.log.levels.WARN)
            else
              open_scratch(title .. ' Output', lines, 'text')
            end
          end)
        end)
      end

      -- =====================================================================
      -- 1. Standalone clang-tidy on current file
      -- =====================================================================
      vim.api.nvim_create_user_command('ClangTidyFile', function()
        local file = vim.fn.expand '%:p'
        if file == '' then
          return
        end
        local cc = find_compile_commands()
        local cmd = { 'clang-tidy', file }
        if cc then
          table.insert(cmd, '-p')
          table.insert(cmd, vim.fs.dirname(cc))
        else
          table.insert(cmd, '--')
          if file:match '%.cuh?$' then
            vim.list_extend(cmd, {
              '-x', 'cuda',
              '--cuda-path=' .. get_cuda_path(),
              '--cuda-gpu-arch=' .. get_cuda_arch(),
              '-I/usr/include',
              '-Wno-unknown-cuda-version',
              '-std=c++20',
            })
          else
            vim.list_extend(cmd, { '-std=c++20', '-Wall', '-Wextra' })
          end
        end
        run_to_quickfix('clang-tidy', cmd, '%f:%l:%c: %t%*[^:]: %m')
      end, { desc = 'Run standalone clang-tidy on current file' })

      -- =====================================================================
      -- 2. Project-wide cppcheck
      -- =====================================================================
      vim.api.nvim_create_user_command('CppcheckProject', function()
        local cc = find_compile_commands()
        local cmd = {
          'cppcheck',
          '--enable=warning,style,performance,portability,information',
          '--inconclusive',
          '--inline-suppr',
          '--suppress=missingIncludeSystem',
          '--suppress=unmatchedSuppression',
          '--template={file}:{line}:{column}: {severity}: [{id}] {message}',
        }
        if cc then
          table.insert(cmd, '--project=' .. cc)
        else
          table.insert(cmd, '--std=c++20')
          table.insert(cmd, vim.fn.getcwd())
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
        local cmd = {
          'clang++',
          '--analyze',
          '-Xanalyzer', '-analyzer-output=text',
          '-Xanalyzer', '-analyzer-checker=core,cplusplus,deadcode,unix,security,optin.performance',
          '-std=c++20',
        }
        if file:match '%.cuh?$' then
          vim.list_extend(cmd, {
            '-x', 'cuda',
            '--cuda-path=' .. get_cuda_path(),
            '--cuda-gpu-arch=' .. get_cuda_arch(),
            '-I/usr/include',
            '-Wno-unknown-cuda-version',
          })
        end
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
        local cmd = { iwyu_bin, '-std=c++20' }
        if file:match '%.cuh?$' then
          vim.list_extend(cmd, {
            '-x', 'cuda',
            '--cuda-path=' .. get_cuda_path(),
            '--cuda-gpu-arch=' .. get_cuda_arch(),
            '-I/usr/include',
            '-Wno-unknown-cuda-version',
          })
        end
        table.insert(cmd, file)
        vim.notify('Running Include-What-You-Use...', vim.log.levels.INFO)
        vim.system(cmd, { text = true }, function(res)
          vim.schedule(function()
            local lines = vim.split((res.stdout or '') .. '\n' .. (res.stderr or ''), '\n')
            open_scratch('IWYU: ' .. vim.fn.fnamemodify(file, ':t'), lines, 'text')
          end)
        end)
      end, { desc = 'Run include-what-you-use on current file' })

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
          '-c', file,
          '-o', tmp_obj,
        }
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
            local body = vim.split((res.stderr or '') .. '\n' .. (res.stdout or ''), '\n', { trimempty = true })
            vim.list_extend(header, body)
            open_scratch('PTXAS Resources (' .. arch .. ')', header, 'text')
          end)
        end)
      end, { nargs = '?', desc = 'Inspect CUDA kernel registers, shared memory, and lmem spills via ptxas -v' })

      -- =====================================================================
      -- 6. PTX & SASS Disassembly Viewers (for Kernel Optimization)
      -- =====================================================================
      vim.api.nvim_create_user_command('CudaViewPtx', function(opts)
        local file = vim.fn.expand '%:p'
        if not file:match '%.cu$' then
          vim.notify('Open a .cu file to compile and inspect PTX', vim.log.levels.WARN)
          return
        end
        local arch = (opts.args ~= '' and opts.args) or get_cuda_arch()
        local tmp_ptx = '/tmp/nvim_kernel.ptx'
        local cmd = { 'nvcc', '-arch=' .. arch, '-O3', '-lineinfo', '--ptx', file, '-o', tmp_ptx }
        vim.notify('Compiling PTX (' .. arch .. ')...', vim.log.levels.INFO)
        vim.system(cmd, { text = true }, function(res)
          vim.schedule(function()
            if res.code ~= 0 then
              local err = vim.split((res.stderr or '') .. '\n' .. (res.stdout or ''), '\n')
              open_scratch('PTX Compile Error', err, 'text')
              return
            end
            local lines = vim.fn.readfile(tmp_ptx)
            open_scratch('PTX (' .. arch .. '): ' .. vim.fn.fnamemodify(file, ':t'), lines, 'asm')
          end)
        end)
      end, { nargs = '?', desc = 'Compile current .cu to PTX and inspect in split' })

      vim.api.nvim_create_user_command('CudaViewSass', function(opts)
        local file = vim.fn.expand '%:p'
        if not file:match '%.cu$' then
          vim.notify('Open a .cu file to compile and inspect SASS', vim.log.levels.WARN)
          return
        end
        local arch = (opts.args ~= '' and opts.args) or get_cuda_arch()
        local tmp_cubin = '/tmp/nvim_kernel.cubin'
        vim.notify('Compiling cubin & dumping SASS (' .. arch .. ')...', vim.log.levels.INFO)
        vim.system({ 'nvcc', '-arch=' .. arch, '-O3', '-lineinfo', '-cubin', file, '-o', tmp_cubin }, { text = true }, function(res)
          if res.code ~= 0 then
            vim.schedule(function()
              local err = vim.split((res.stderr or '') .. '\n' .. (res.stdout or ''), '\n')
              open_scratch('SASS Compile Error', err, 'text')
            end)
            return
          end
          vim.system({ 'nvdisasm', '--print-line-info-inline', '--print-code', tmp_cubin }, { text = true }, function(dump)
            vim.schedule(function()
              local lines = vim.split((dump.stdout or '') .. '\n' .. (dump.stderr or ''), '\n')
              open_scratch('SASS (' .. arch .. '): ' .. vim.fn.fnamemodify(file, ':t'), lines, 'asm')
            end)
          end)
        end)
      end, { nargs = '?', desc = 'Compile current .cu to cubin and view SASS disassembly' })

      -- =====================================================================
      -- 7. NVIDIA compute-sanitizer Suite (memcheck, racecheck, initcheck, synccheck)
      -- =====================================================================
      local last_sanitizer_bin = nil

      local function run_compute_sanitizer(tool)
        local default_bin = last_sanitizer_bin or (vim.fn.getcwd() .. '/')
        local bin = vim.fn.input('Binary for compute-sanitizer (' .. tool .. '): ', default_bin, 'file')
        if not bin or bin == '' then
          return
        end
        last_sanitizer_bin = bin
        local args = vim.fn.input('Binary arguments (optional): ')
        local cmd = string.format(
          'compute-sanitizer --tool %s --show-backtrace=yes %s %s',
          tool,
          vim.fn.shellescape(bin),
          args or ''
        )
        vim.cmd('botright 16split | terminal ' .. cmd)
      end

      vim.api.nvim_create_user_command('CudaSanitizer', function(opts)
        local tool = (opts.args ~= '' and opts.args) or 'memcheck'
        run_compute_sanitizer(tool)
      end, {
        nargs = '?',
        complete = function()
          return { 'memcheck', 'racecheck', 'initcheck', 'synccheck' }
        end,
        desc = 'Run NVIDIA compute-sanitizer (memcheck|racecheck|initcheck|synccheck)',
      })

      -- =====================================================================
      -- 8. Bear compile_commands.json Generator (for Make / custom builds)
      -- =====================================================================
      vim.api.nvim_create_user_command('BearGenerate', function(opts)
        local build_cmd = opts.args ~= '' and opts.args or vim.fn.input('Build command for bear (e.g. make -B -j): ', 'make -B -j')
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
      vim.keymap.set('n', '<leader>am', '<cmd>CudaSanitizer memcheck<cr>', { desc = '[A]nalysis CUDA: compute-sanitizer [m]emcheck' })
      vim.keymap.set('n', '<leader>ar', '<cmd>CudaSanitizer racecheck<cr>', { desc = '[A]nalysis CUDA: compute-sanitizer [r]acecheck' })
      vim.keymap.set('n', '<leader>au', '<cmd>CudaSanitizer initcheck<cr>', { desc = '[A]nalysis CUDA: compute-sanitizer initcheck ([u]ninit)' })
      vim.keymap.set('n', '<leader>ay', '<cmd>CudaSanitizer synccheck<cr>', { desc = '[A]nalysis CUDA: compute-sanitizer s[y]nccheck' })
      vim.keymap.set('n', '<leader>ab', '<cmd>BearGenerate<cr>', { desc = '[A]nalysis: Generate compile_commands via [B]ear' })
    end,
  },
}
