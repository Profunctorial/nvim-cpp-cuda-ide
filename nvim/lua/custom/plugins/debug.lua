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

      -- Mason integration for debug adapters
      'mason-org/mason.nvim',
      'jay-babu/mason-nvim-dap.nvim',
    },
    keys = {
      { '<F5>', function() require('dap').continue() end, desc = 'Debug: Start / Continue' },
      { '<F10>', function() require('dap').step_over() end, desc = 'Debug: Step Over' },
      { '<F11>', function() require('dap').step_into() end, desc = 'Debug: Step Into' },
      { '<F12>', function() require('dap').step_out() end, desc = 'Debug: Step Out' },
      { '<F9>', function() require('dap').toggle_breakpoint() end, desc = 'Debug: Toggle Breakpoint' },
      { '<leader>dc', function() require('dap').continue() end, desc = '[D]ebug: Start / [C]ontinue' },
      { '<leader>dn', function() require('dap').step_over() end, desc = '[D]ebug: Step Over ([N]ext)' },
      { '<leader>di', function() require('dap').step_into() end, desc = '[D]ebug: Step [I]nto' },
      { '<leader>do', function() require('dap').step_out() end, desc = '[D]ebug: Step [O]ut' },
      { '<leader>db', function() require('dap').toggle_breakpoint() end, desc = '[D]ebug: Toggle [B]reakpoint' },
      {
        '<leader>dB',
        function()
          require('dap').set_breakpoint(vim.fn.input 'Breakpoint condition (e.g. threadIdx.x == 0): ')
        end,
        desc = '[D]ebug: Conditional [B]reakpoint',
      },
      {
        '<leader>dl',
        function()
          require('dap').set_breakpoint(nil, nil, vim.fn.input 'Log point message: ')
        end,
        desc = '[D]ebug: Set [L]ogpoint',
      },
      { '<leader>dr', function() require('dap').run_to_cursor() end, desc = '[D]ebug: [R]un to Cursor' },
      { '<leader>dR', function() require('dap').restart() end, desc = '[D]ebug: [R]estart' },
      { '<leader>dx', function() require('dap').terminate() end, desc = '[D]ebug: Terminate' },
      { '<leader>du', function() require('dapui').toggle() end, desc = '[D]ebug: Toggle [U]I' },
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
      { '<leader>dM', '<cmd>CudaMemcheckToggle<cr>', desc = '[D]ebug CUDA: Toggle [M]emcheck' },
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

      -- 1. cpptools (OpenDebugAD7) -> GDB/MI bridge used by cuda-gdb (and gdb)
      dap.adapters.cppdbg = {
        id = 'cppdbg',
        type = 'executable',
        command = mason_bin .. 'OpenDebugAD7',
      }

      -- 2. codelldb -> Fast native LLDB adapter for C++
      dap.adapters.codelldb = {
        type = 'server',
        port = '${port}',
        executable = {
          command = mason_bin .. 'codelldb',
          args = { '--port', '${port}' },
        },
      }

      -- 3. Native GNU GDB 17+ DAP (--interpreter=dap)
      dap.adapters.gdb = {
        type = 'executable',
        command = 'gdb',
        args = { '--interpreter=dap', '--eval-command', 'set print pretty on' },
      }

      -- 4. System LLVM lldb-dap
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

      -- Helper to remember last debugged executable & arguments across launches
      local last_program = nil
      local last_args = ''

      local function pick_program()
        local default_path = last_program or (vim.fn.getcwd() .. '/')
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

      local cuda_setup_base = {
        {
          text = '-enable-pretty-printing',
          description = 'Enable GDB pretty printing',
          ignoreFailures = true,
        },
        {
          text = 'set cuda api_failures stop',
          description = 'Stop on CUDA API failures',
          ignoreFailures = true,
        },
      }

      local cuda_setup_break_on_launch = vim.list_extend(vim.deepcopy(cuda_setup_base), {
        {
          text = 'set cuda break_on_launch application',
          description = 'Break automatically when any application GPU kernel launches',
          ignoreFailures = true,
        },
      })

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
          type = 'cppdbg',
          request = 'launch',
          program = pick_program,
          args = pick_args,
          cwd = '${workspaceFolder}',
          stopAtEntry = false,
          MIMode = 'gdb',
          miDebuggerPath = cuda_gdb_path,
          setupCommands = cuda_setup_base,
        },
        {
          name = 'CUDA: Launch with cuda-gdb (Break on Kernel Launch)',
          type = 'cppdbg',
          request = 'launch',
          program = pick_program,
          args = pick_args,
          cwd = '${workspaceFolder}',
          stopAtEntry = false,
          MIMode = 'gdb',
          miDebuggerPath = cuda_gdb_path,
          setupCommands = cuda_setup_break_on_launch,
        },
        {
          name = 'CUDA: Attach cuda-gdb to Process (e.g. Python/PyTorch/vLLM)',
          type = 'cppdbg',
          request = 'attach',
          program = pick_program,
          processId = require('dap.utils').pick_process,
          MIMode = 'gdb',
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
          cwd = '${workspaceFolder}',
          stopAtBeginningOfMainSubprogram = false,
        },
      }

      -- CUDA files list cuda-gdb configs first, then C++ configs; C++ files list C++ configs first, then cuda-gdb
      dap.configurations.cuda = vim.list_extend(vim.deepcopy(cuda_configs), cpp_configs)
      dap.configurations.cpp = vim.list_extend(vim.deepcopy(cpp_configs), cuda_configs)
      dap.configurations.c = dap.configurations.cpp

      -- =====================================================================
      -- CUDA-GDB GPU Inspection Commands (send MI -exec to active DAP session)
      -- =====================================================================
      local cuda_memcheck_on = false

      local function cuda_gdb_exec(cmd)
        local session = dap.session()
        if not session then
          vim.notify('No active DAP session. Start a cuda-gdb session (<F5>) first.', vim.log.levels.WARN)
          return
        end
        local is_cppdbg = session.config and session.config.type == 'cppdbg'
        local expr = is_cppdbg and ('-exec ' .. cmd) or cmd
        dap.repl.open()
        dap.repl.execute(expr)
      end

      vim.api.nvim_create_user_command('CudaKernels', function()
        cuda_gdb_exec 'info cuda kernels'
      end, { desc = 'cuda-gdb: list active GPU kernels' })

      vim.api.nvim_create_user_command('CudaThreads', function()
        cuda_gdb_exec 'info cuda threads'
      end, { desc = 'cuda-gdb: list active GPU threads' })

      vim.api.nvim_create_user_command('CudaWarps', function()
        cuda_gdb_exec 'info cuda warps'
      end, { desc = 'cuda-gdb: list active GPU warps' })

      vim.api.nvim_create_user_command('CudaLanes', function()
        cuda_gdb_exec 'info cuda lanes'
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

      vim.api.nvim_create_user_command('CudaMemcheckToggle', function()
        cuda_memcheck_on = not cuda_memcheck_on
        local state = cuda_memcheck_on and 'on' or 'off'
        cuda_gdb_exec('set cuda memcheck ' .. state)
        vim.notify('cuda-gdb memcheck: ' .. state)
      end, { desc = 'cuda-gdb: toggle built-in GPU memcheck' })

      vim.api.nvim_create_user_command('CudaGdbExec', function(opts)
        if opts.args ~= '' then
          cuda_gdb_exec(opts.args)
        end
      end, { nargs = '+', desc = 'cuda-gdb: run raw GDB/CUDA-GDB command in active session' })

      -- Interactive cuda-gdb split terminal for raw SASS / register / PTX debugging
      vim.api.nvim_create_user_command('CudaGdbTerminal', function(opts)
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
