-- Best-in-class C++ & CUDA Debugging Experience
-- Supports:
--   1. cuda-gdb (GPU kernels + host C++ via cpptools OpenDebugAD7 GDB/MI bridge)
--   2. codelldb (fast native LLDB for C++ / STL pretty-printing / disassembly)
--   3. gdb 17.1 native DAP (--interpreter=dap)
--   4. lldb-dap (system LLVM 21)
--   5. Attach-to-PID for debugging custom CUDA/C++ ops loaded inside Python/PyTorch/vLLM
--   6. Dedicated CUDA-GDB kernel/warp/thread/lane/focus/memcheck inspection commands

return {
  {
    'mfussenegger/nvim-dap',
    dependencies = {
      -- IDE Debugger UI (scopes, watches, breakpoints, call stacks, REPL, console)
      'rcarriga/nvim-dap-ui',
      'nvim-neotest/nvim-nio',

      -- Inline virtual text showing variable values next to code while stepping
      {
        'theHamsta/nvim-dap-virtual-text',
        opts = {
          enabled = true,
          highlight_changed_variables = true,
          highlight_new_as_changed = true,
          show_stop_reason = true,
          commented = false,
          virt_text_pos = 'eol',
        },
      },

      -- Persist breakpoints, conditional breakpoints & logpoints across Neovim restarts
      {
        'Weissle/persistent-breakpoints.nvim',
        event = 'BufReadPost',
        opts = {
          load_breakpoints_event = { 'BufReadPost' },
        },
      },

      -- Instruction-level disassembly & stepping view inside DAP / DAP-UI
      {
        'Jorenar/nvim-dap-disasm',
        opts = {
          dapui_register = true,
          repl_commands = true,
          sign = 'DapStopped',
          ins_before_memref = 16,
          ins_after_memref = 16,
        },
      },

      -- Mason integration for debug adapters
      'mason-org/mason.nvim',
      'jay-babu/mason-nvim-dap.nvim',
    },
    keys = {
      { '<F5>', function() require('dap').continue() end, desc = 'Debug: Start / Continue' },
      { '<F10>', function() require('dap').step_over() end, desc = 'Debug: Step Over' },
      { '<F11>', function() require('dap').step_into() end, desc = 'Debug: Step Into' },
      { '<F12>', function() require('dap').step_out() end, desc = 'Debug: Step Out' },
      { '<F9>', function() require('persistent-breakpoints.api').toggle_breakpoint() end, desc = 'Debug: Toggle Breakpoint (Persistent)' },
      { '<leader>dc', function() require('dap').continue() end, desc = '[D]ebug: Start / [C]ontinue' },
      { '<leader>dn', function() require('dap').step_over() end, desc = '[D]ebug: Step Over ([N]ext)' },
      { '<leader>di', function() require('dap').step_into() end, desc = '[D]ebug: Step [I]nto' },
      { '<leader>do', function() require('dap').step_out() end, desc = '[D]ebug: Step [O]ut' },
      { '<leader>db', function() require('persistent-breakpoints.api').toggle_breakpoint() end, desc = '[D]ebug: Toggle [B]reakpoint (Persistent)' },
      {
        '<leader>dB',
        function()
          local cond = vim.fn.input 'Breakpoint condition (e.g. threadIdx.x == 0): '
          if cond ~= '' then
            require('persistent-breakpoints.api').set_conditional_breakpoint(cond)
          end
        end,
        desc = '[D]ebug: Conditional [B]reakpoint (Persistent)',
      },
      {
        '<leader>dl',
        function()
          local msg = vim.fn.input 'Log point message: '
          if msg ~= '' then
            require('persistent-breakpoints.api').set_log_point(msg)
          end
        end,
        desc = '[D]ebug: Set [L]ogpoint (Persistent)',
      },
      {
        '<leader>dC',
        function()
          require('persistent-breakpoints.api').clear_all_breakpoints()
          vim.notify('Cleared all breakpoints', vim.log.levels.INFO)
        end,
        desc = '[D]ebug: [C]lear All Breakpoints',
      },
      { '<leader>dD', '<cmd>DapDisasm<cr>', desc = '[D]ebug: Toggle [D]isassembly View' },
      { '<leader>dE', '<cmd>DapEnv<cr>', desc = '[D]ebug: Set/Toggle [E]nv Vars (CUDA_LAUNCH_BLOCKING)' },
      { '<leader>dJ', '<cmd>DapLoadLaunchJson<cr>', desc = '[D]ebug: Load .vscode/launch.[J]son' },
      { '<leader>dr', function() require('dap').run_to_cursor() end, desc = '[D]ebug: [R]un to Cursor' },
      { '<leader>dR', function() require('dap').restart() end, desc = '[D]ebug: [R]estart' },
      { '<leader>dx', function() require('dap').terminate() end, desc = '[D]ebug: Terminate' },
      { '<leader>du', function() require('dapui').toggle() end, desc = '[D]ebug: Toggle [U]I' },
      { '<leader>dv', '<cmd>DapVirtualTextToggle<cr>', desc = '[D]ebug: Toggle [V]irtual Text' },
      {
        '<leader>de',
        function()
          require('dapui').eval(nil, { enter = true })
        end,
        mode = { 'n', 'v' },
        desc = '[D]ebug: [E]valuate expression',
      },
      {
        '<leader>dp',
        function()
          require('dap.ui.widgets').hover()
        end,
        desc = '[D]ebug: Hover [P]review variable',
      },
      -- CUDA-GDB GPU inspection keymaps
      { '<leader>dK', '<cmd>CudaKernels<cr>', desc = '[D]ebug CUDA: Info [K]ernels' },
      { '<leader>dT', '<cmd>CudaThreads<cr>', desc = '[D]ebug CUDA: Info [T]hreads' },
      { '<leader>dW', '<cmd>CudaWarps<cr>', desc = '[D]ebug CUDA: Info [W]arps' },
      { '<leader>dL', '<cmd>CudaLanes<cr>', desc = '[D]ebug CUDA: Info [L]anes' },
      { '<leader>dF', '<cmd>CudaFocus<cr>', desc = '[D]ebug CUDA: Switch [F]ocus (block/thread)' },
      { '<leader>dM', '<cmd>CudaMemcheckToggle<cr>', desc = '[D]ebug CUDA: Run [M]emcheck (compute-sanitizer)' },
      { '<leader>dG', '<cmd>CudaGdbTerminal<cr>', desc = '[D]ebug CUDA: Interactive cuda-[G]db Terminal' },
    },
    config = function()
      local dap = require 'dap'
      local dapui = require 'dapui'

      require('mason-nvim-dap').setup {
        automatic_installation = false,
        ensure_installed = { 'codelldb', 'cpptools' },
        handlers = {},
      }

      -- Clean IDE DAP UI layout
      dapui.setup {
        icons = { expanded = '▾', collapsed = '▸', current_frame = '*' },
        controls = {
          icons = {
            pause = '⏸',
            play = '▶',
            step_into = '⏎',
            step_over = '⏭',
            step_out = '⏮',
            step_back = 'b',
            run_last = '▶▶',
            terminate = '⏹',
            disconnect = '⏏',
          },
        },
        layouts = {
          {
            elements = {
              { id = 'scopes', size = 0.40 },
              { id = 'watches', size = 0.25 },
              { id = 'stacks', size = 0.20 },
              { id = 'breakpoints', size = 0.15 },
            },
            position = 'left',
            size = 44,
          },
          {
            elements = {
              { id = 'repl', size = 0.55 },
              { id = 'console', size = 0.45 },
            },
            position = 'bottom',
            size = 14,
          },
        },
      }

      -- Breakpoint & current-line visual signs (respect active colorscheme if defined)
      if vim.tbl_isempty(vim.api.nvim_get_hl(0, { name = 'DapBreak' })) then
        vim.api.nvim_set_hl(0, 'DapBreak', { fg = '#F85149' })
      end
      if vim.tbl_isempty(vim.api.nvim_get_hl(0, { name = 'DapStop' })) then
        vim.api.nvim_set_hl(0, 'DapStop', { fg = '#A9F030' })
      end
      if vim.tbl_isempty(vim.api.nvim_get_hl(0, { name = 'DapStoppedLine' })) then
        vim.api.nvim_set_hl(0, 'DapStoppedLine', { bg = '#1F2F12' })
      end

      local bp_icons = vim.g.have_nerd_font and {
        Breakpoint = '●',
        BreakpointCondition = '◆',
        BreakpointRejected = '',
        LogPoint = '◉',
        Stopped = '▶',
      } or {
        Breakpoint = 'B',
        BreakpointCondition = 'C',
        BreakpointRejected = 'R',
        LogPoint = 'L',
        Stopped = '>',
      }

      for kind, icon in pairs(bp_icons) do
        local hl = (kind == 'Stopped') and 'DapStop' or 'DapBreak'
        local linehl = (kind == 'Stopped') and 'DapStoppedLine' or ''
        vim.fn.sign_define('Dap' .. kind, { text = icon, texthl = hl, linehl = linehl, numhl = hl })
      end

      -- Automatically open/close DAP UI
      dap.listeners.after.event_initialized['dapui_config'] = function()
        dapui.open()
      end
      dap.listeners.before.event_terminated['dapui_config'] = function()
        dapui.close()
      end
      dap.listeners.before.event_exited['dapui_config'] = function()
        dapui.close()
      end

      -- =====================================================================
      -- Debug Adapters
      -- =====================================================================
      local mason_bin = vim.fn.stdpath 'data' .. '/mason/bin/'
      local cuda_dap_script = vim.fn.stdpath 'config' .. '/scripts/cuda_gdb_dap.py'

      -- 1. Dedicated CUDA-GDB DAP adapter (speaks GDB/MI2 directly to cuda-gdb,
      --    preserving GPU kernel focus, stepping, locals, watches, and break_on_launch)
      dap.adapters.cuda_gdb = {
        type = 'executable',
        command = 'python3',
        args = { cuda_dap_script },
      }

      -- 2. cpptools (OpenDebugAD7) -> fallback GDB/MI bridge for host C++
      dap.adapters.cppdbg = {
        id = 'cppdbg',
        type = 'executable',
        command = mason_bin .. 'OpenDebugAD7',
      }

      -- 3. codelldb -> Fast native LLDB adapter for C++
      dap.adapters.codelldb = {
        type = 'server',
        port = '${port}',
        executable = {
          command = mason_bin .. 'codelldb',
          args = { '--port', '${port}' },
        },
      }

      -- 4. Native GNU GDB 17+ DAP (--interpreter=dap)
      dap.adapters.gdb = {
        type = 'executable',
        command = 'gdb',
        args = { '--interpreter=dap', '--eval-command', 'set print pretty on' },
      }

      -- 5. System LLVM lldb-dap
      local lldb_dap_cmd = vim.fn.exepath 'lldb-dap'
      if lldb_dap_cmd == '' then
        lldb_dap_cmd = vim.fn.exepath 'lldb-dap-21'
      end
      if lldb_dap_cmd ~= '' then
        dap.adapters.lldb_dap = {
          type = 'executable',
          command = lldb_dap_cmd,
          name = 'lldb_dap',
        }
      end

      -- Helper to auto-detect newest built executable and remember last debugged binary
      local last_program = nil
      local last_args = ''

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
              if
                typ == 'file'
                and not name:match '%.[oa]$'
                and not name:match '%.so'
                and not name:match '%.txt$'
                and not name:match '%.json$'
                and not name:match '%.ninja$'
                and not name:match '^%.'
              then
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

      local function pick_program()
        local default_path = last_program or find_default_binary()
        local prog = vim.fn.input('Path to executable: ', default_path, 'file')
        if prog and prog ~= '' then
          last_program = prog
        end
        return prog
      end

      local function pick_args()
        local input = vim.fn.input('Program arguments (optional): ', last_args)
        last_args = input or ''
        if last_args == '' then
          return {}
        end
        return vim.split(last_args, '%s+', { trimempty = true })
      end

      -- Configurable debug environment variables (e.g. CUDA_LAUNCH_BLOCKING=1, CUDA_VISIBLE_DEVICES=0)
      local dap_env = {}

      local function get_dap_env()
        return vim.deepcopy(dap_env)
      end

      vim.api.nvim_create_user_command('DapCudaBlocking', function()
        if dap_env.CUDA_LAUNCH_BLOCKING == '1' then
          dap_env.CUDA_LAUNCH_BLOCKING = nil
          vim.notify('DAP env: CUDA_LAUNCH_BLOCKING=OFF', vim.log.levels.INFO)
        else
          dap_env.CUDA_LAUNCH_BLOCKING = '1'
          vim.notify('DAP env: CUDA_LAUNCH_BLOCKING=1 (synchronous kernel errors)', vim.log.levels.INFO)
        end
      end, { desc = 'Toggle CUDA_LAUNCH_BLOCKING=1 for DAP launch sessions' })

      vim.api.nvim_create_user_command('DapEnv', function(opts)
        local input = opts.args
        if input == '' then
          local current = {}
          for k, v in pairs(dap_env) do
            table.insert(current, k .. '=' .. v)
          end
          table.sort(current)
          input = vim.fn.input(
            'DAP env (KEY=VAL space-separated, or "clear"): ',
            #current > 0 and table.concat(current, ' ') or 'CUDA_LAUNCH_BLOCKING=1'
          )
        end
        if input == '' then
          return
        end
        if vim.trim(input) == 'clear' then
          dap_env = {}
          vim.notify('Cleared all DAP environment overrides', vim.log.levels.INFO)
          return
        end
        for token in input:gmatch '%S+' do
          local k, v = token:match '^([%w_]+)=(.*)$'
          if k then
            if v == '' then
              dap_env[k] = nil
            else
              dap_env[k] = v
            end
          end
        end
        local summary = {}
        for k, v in pairs(dap_env) do
          table.insert(summary, k .. '=' .. v)
        end
        table.sort(summary)
        vim.notify('DAP env: ' .. (#summary > 0 and table.concat(summary, ' ') or '(empty)'), vim.log.levels.INFO)
      end, { nargs = '*', desc = 'Set environment variables for DAP launch sessions (e.g. CUDA_LAUNCH_BLOCKING=1)' })

      -- Configure modern nvim-dap native .vscode/launch.json type -> filetype mapping
      -- (nvim-dap automatically discovers ./.vscode/launch.json on-demand without deprecated load_launchjs)
      local vscode_dap = require 'dap.ext.vscode'
      vscode_dap.type_to_filetypes = vim.tbl_extend('force', vscode_dap.type_to_filetypes or {}, {
        cuda_gdb = { 'cuda', 'cpp', 'c' },
        cppdbg = { 'cpp', 'c', 'cuda' },
        codelldb = { 'cpp', 'c', 'cuda' },
        lldb = { 'cpp', 'c', 'cuda' },
        gdb = { 'cpp', 'c', 'cuda' },
      })

      vim.api.nvim_create_user_command('DapLoadLaunchJson', function()
        local launch_path = vim.fn.getcwd() .. '/.vscode/launch.json'
        if vim.fn.filereadable(launch_path) ~= 1 then
          vim.notify('No .vscode/launch.json found in ' .. vim.fn.getcwd(), vim.log.levels.WARN)
          return
        end
        local ok, cfgs = pcall(vscode_dap.getconfigs, launch_path)
        if not ok then
          vim.notify('Failed to parse .vscode/launch.json: ' .. tostring(cfgs), vim.log.levels.ERROR)
          return
        end
        vim.notify(string.format('Detected %d config(s) in .vscode/launch.json (available via <F5>)', #(cfgs or {})), vim.log.levels.INFO)
      end, { desc = 'Inspect / verify VS Code .vscode/launch.json configurations for nvim-dap' })

      local cuda_setup_base = {
        {
          text = 'set cuda api_failures stop',
          description = 'Stop on CUDA API failures',
          ignoreFailures = true,
        },
      }

      local cuda_gdb_path = vim.fn.exepath 'cuda-gdb'
      if cuda_gdb_path == '' then
        cuda_gdb_path = vim.fn.filereadable '/usr/local/cuda/bin/cuda-gdb' == 1 and '/usr/local/cuda/bin/cuda-gdb' or '/usr/bin/cuda-gdb'
      end

      -- =====================================================================
      -- Launch & Attach Configurations (CUDA + C++)
      -- =====================================================================
      local cuda_configs = {
        {
          name = 'CUDA: Launch with cuda-gdb (Host + GPU)',
          type = 'cuda_gdb',
          request = 'launch',
          program = pick_program,
          args = pick_args,
          env = get_dap_env,
          cwd = '${workspaceFolder}',
          stopAtEntry = false,
          miDebuggerPath = cuda_gdb_path,
          setupCommands = cuda_setup_base,
        },
        {
          name = 'CUDA: Launch with cuda-gdb (Break on Kernel Launch)',
          type = 'cuda_gdb',
          request = 'launch',
          program = pick_program,
          args = pick_args,
          env = get_dap_env,
          cwd = '${workspaceFolder}',
          stopAtEntry = false,
          breakOnKernelLaunch = true,
          miDebuggerPath = cuda_gdb_path,
          setupCommands = cuda_setup_base,
        },
        {
          name = 'CUDA: Attach cuda-gdb to Process (e.g. Python/PyTorch/vLLM)',
          type = 'cuda_gdb',
          request = 'attach',
          program = pick_program,
          processId = require('dap.utils').pick_process,
          miDebuggerPath = cuda_gdb_path,
          setupCommands = cuda_setup_base,
        },
      }

      local cpp_configs = {
        {
          name = 'C++: Launch with codelldb',
          type = 'codelldb',
          request = 'launch',
          program = pick_program,
          args = pick_args,
          env = get_dap_env,
          cwd = '${workspaceFolder}',
          stopOnEntry = false,
        },
        {
          name = 'C++: Attach codelldb to Process (e.g. Python/PyTorch)',
          type = 'codelldb',
          request = 'attach',
          pid = require('dap.utils').pick_process,
          cwd = '${workspaceFolder}',
        },
        {
          name = 'C++: Launch with native GDB 17 (DAP)',
          type = 'gdb',
          request = 'launch',
          program = pick_program,
          args = pick_args,
          env = get_dap_env,
          cwd = '${workspaceFolder}',
          stopAtBeginningOfMainSubprogram = false,
        },
      }

      -- CUDA files list cuda-gdb configs first, then C++ configs; C++ files list C++ configs first, then cuda-gdb
      dap.configurations.cuda = vim.list_extend(vim.deepcopy(cuda_configs), cpp_configs)
      dap.configurations.cpp = vim.list_extend(vim.deepcopy(cpp_configs), cuda_configs)
      dap.configurations.c = dap.configurations.cpp

      -- =====================================================================
      -- CUDA-GDB GPU Inspection Commands
      -- =====================================================================
      local function show_cuda_float(title, text)
        local lines = vim.split(text or '', '\n')
        while #lines > 0 and lines[#lines] == '' do
          table.remove(lines)
        end
        if #lines == 0 then
          lines = { '(no output)' }
        end

        local max_w = #title + 6
        for _, l in ipairs(lines) do
          max_w = math.max(max_w, #l)
        end
        local width = math.min(math.max(max_w + 2, 48), math.floor(vim.o.columns * 0.88))
        local height = math.min(#lines, math.floor(vim.o.lines * 0.6))

        local buf = vim.api.nvim_create_buf(false, true)
        vim.bo[buf].bufhidden = 'wipe'
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
        vim.bo[buf].modifiable = false

        local win = vim.api.nvim_open_win(buf, true, {
          relative = 'editor',
          width = width,
          height = height,
          row = math.floor((vim.o.lines - height) / 2),
          col = math.floor((vim.o.columns - width) / 2),
          style = 'minimal',
          border = 'rounded',
          title = ' ' .. title .. ' ',
          title_pos = 'center',
        })
        vim.wo[win].wrap = false
        vim.wo[win].list = false
        vim.keymap.set('n', 'q', '<cmd>close<cr>', { buffer = buf, silent = true })
        vim.keymap.set('n', '<Esc>', '<cmd>close<cr>', { buffer = buf, silent = true })
      end

      local function cuda_gdb_exec(cmd, popup_title)
        local session = dap.session()
        if not session then
          vim.notify('No active DAP session. Start a cuda-gdb session (<F5>) first.', vim.log.levels.WARN)
          return
        end
        local is_cppdbg = session.config and session.config.type == 'cppdbg'
        local expr = is_cppdbg and ('-exec ' .. cmd) or cmd

        session:request('evaluate', {
          expression = expr,
          frameId = session.current_frame and session.current_frame.id or nil,
          context = 'repl',
        }, function(err, resp)
          vim.schedule(function()
            if err then
              vim.notify('cuda-gdb: ' .. tostring(err.message or err), vim.log.levels.ERROR)
              return
            end
            local result = (resp and resp.result) or ''
            if result ~= '' then
              dap.repl.append(result)
            end
            if popup_title then
              show_cuda_float(popup_title, result)
            elseif result ~= '' then
              vim.notify(vim.trim(result), vim.log.levels.INFO)
            end
          end)
        end)
      end

      vim.api.nvim_create_user_command('CudaKernels', function()
        cuda_gdb_exec('info cuda kernels', 'CUDA Kernels')
      end, { desc = 'cuda-gdb: list active GPU kernels' })

      vim.api.nvim_create_user_command('CudaThreads', function()
        cuda_gdb_exec('info cuda threads', 'CUDA Threads')
      end, { desc = 'cuda-gdb: list active GPU threads' })

      vim.api.nvim_create_user_command('CudaWarps', function()
        cuda_gdb_exec('info cuda warps', 'CUDA Warps')
      end, { desc = 'cuda-gdb: list active GPU warps' })

      vim.api.nvim_create_user_command('CudaLanes', function()
        cuda_gdb_exec('info cuda lanes', 'CUDA Lanes')
      end, { desc = 'cuda-gdb: list lanes in current warp' })

      vim.api.nvim_create_user_command('CudaFocus', function(opts)
        local target = opts.args
        if target == '' then
          target = vim.fn.input 'CUDA focus (e.g. block (0,0,0) thread (0,0,0)): '
        end
        if target ~= '' then
          cuda_gdb_exec('cuda ' .. target)
        end
      end, { nargs = '*', desc = 'cuda-gdb: switch active GPU block/thread focus' })

      -- CUDA 12+ removed built-in cuda-gdb memcheck in favor of compute-sanitizer
      vim.api.nvim_create_user_command('CudaMemcheckToggle', function(opts)
        if vim.fn.executable 'compute-sanitizer' ~= 1 then
          vim.notify('compute-sanitizer not found in PATH', vim.log.levels.ERROR)
          return
        end
        local prog = opts.args ~= '' and opts.args or pick_program()
        if not prog or prog == '' then
          return
        end
        local cmd = 'compute-sanitizer --tool memcheck --show-backtrace=yes ' .. vim.fn.shellescape(prog)
        vim.cmd('botright 16split | terminal ' .. cmd)
      end, { nargs = '?', complete = 'file', desc = 'Run NVIDIA compute-sanitizer memcheck (replaces removed cuda-gdb memcheck)' })

      vim.api.nvim_create_user_command('CudaGdbExec', function(opts)
        if opts.args ~= '' then
          cuda_gdb_exec(opts.args, 'cuda-gdb: ' .. opts.args)
        end
      end, { nargs = '+', desc = 'cuda-gdb: run raw GDB/CUDA-GDB command in active session' })

      -- Interactive cuda-gdb split terminal for raw SASS / register / PTX debugging
      vim.api.nvim_create_user_command('CudaGdbTerminal', function(opts)
        if vim.fn.executable 'cuda-gdb' ~= 1 then
          vim.notify('cuda-gdb not found in PATH', vim.log.levels.ERROR)
          return
        end
        local prog = opts.args ~= '' and opts.args or pick_program()
        if not prog or prog == '' then
          return
        end
        vim.cmd('botright 18split | terminal cuda-gdb ' .. vim.fn.shellescape(prog))
        vim.cmd 'startinsert'
      end, { nargs = '?', complete = 'file', desc = 'Open interactive cuda-gdb terminal' })
    end,
  },
}
