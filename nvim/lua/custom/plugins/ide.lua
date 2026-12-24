-- Core VS Code-like IDE ergonomics:
--   * File Explorer (neo-tree)
--   * Buffer Tabs Bar (bufferline)
--   * Rich IDE Statusline with live Build / DAP / LSP / Git status (lualine)
--   * Interactive Breadcrumbs Winbar (dropbar)
--   * Unified Diagnostics / References / Symbols / Quickfix Panel (trouble)
--   * Sticky Function / CUDA Kernel Context (treesitter-context)
--   * Integrated Terminal (toggleterm)
--   * VS Code-style Build & Task Runner: Makefile, .vscode/tasks.json, CMake, shell (overseer)
--   * Project-Wide Search & Replace (grug-far)
--   * Source Control Multi-File Diff & File History (diffview)
--   * Smart LSP / Treesitter Code Folding with Peek (nvim-ufo)
--   * Vertical Indent & Scope Guides (indent-blankline)
--   * Workspace Session Auto-Save & Restore (persistence)

return {
  -- File Explorer (VS Code sidebar)
  {
    'nvim-neo-tree/neo-tree.nvim',
    version = '*',
    dependencies = {
      'nvim-lua/plenary.nvim',
      'nvim-tree/nvim-web-devicons',
      'MunifTanjim/nui.nvim',
    },
    cmd = 'Neotree',
    keys = {
      { '\\', ':Neotree reveal<CR>', desc = 'NeoTree reveal current file', silent = true },
      { '<leader>e', ':Neotree toggle<CR>', desc = 'Toggle File [E]xplorer', silent = true },
    },
    opts = {
      filesystem = {
        follow_current_file = { enabled = true },
        use_libuv_file_watcher = true,
        filtered_items = {
          visible = false,
          hide_dotfiles = false,
          hide_gitignored = false,
        },
        window = {
          mappings = {
            ['\\'] = 'close_window',
          },
        },
      },
    },
  },

  -- VS Code-style Open Editor Tabs Bar (bufferline)
  {
    'akinsho/bufferline.nvim',
    version = '*',
    event = 'VeryLazy',
    dependencies = { 'nvim-tree/nvim-web-devicons' },
    keys = {
      { '<S-h>', '<cmd>BufferLineCyclePrev<cr>', desc = 'Previous buffer tab' },
      { '<S-l>', '<cmd>BufferLineCycleNext<cr>', desc = 'Next buffer tab' },
      { '[b', '<cmd>BufferLineCyclePrev<cr>', desc = 'Previous [b]uffer tab' },
      { ']b', '<cmd>BufferLineCycleNext<cr>', desc = 'Next [b]uffer tab' },
      { '<leader>bp', '<cmd>BufferLineTogglePin<cr>', desc = '[B]uffer: Toggle [P]in tab' },
      { '<leader>bP', '<cmd>BufferLineGroupClose ungrouped<cr>', desc = '[B]uffer: Close non-[P]inned tabs' },
      { '<leader>bO', '<cmd>BufferLineCloseOthers<cr>', desc = '[B]uffer: Close [O]ther tabs' },
      {
        '<leader>bk',
        function()
          local ok, bufremove = pcall(require, 'mini.bufremove')
          if ok then
            bufremove.delete(0, false)
          else
            vim.cmd 'bdelete'
          end
        end,
        desc = '[B]uffer: Close ([K]ill) current tab',
      },
    },
    opts = {
      options = {
        diagnostics = 'nvim_lsp',
        always_show_bufferline = true,
        show_buffer_close_icons = true,
        show_close_icon = false,
        separator_style = 'thin',
        close_command = function(n)
          local ok, bufremove = pcall(require, 'mini.bufremove')
          if ok then
            bufremove.delete(n, false)
          else
            vim.cmd('bdelete ' .. n)
          end
        end,
        diagnostics_indicator = function(_, _, diag)
          local icons = { error = '󰅚 ', warning = '󰀪 ' }
          local ret = (diag.error and icons.error .. diag.error .. ' ' or '')
            .. (diag.warning and icons.warning .. diag.warning or '')
          return vim.trim(ret)
        end,
        offsets = {
          {
            filetype = 'neo-tree',
            text = 'EXPLORER',
            highlight = 'NeoTreeRootName',
            text_align = 'left',
            separator = true,
          },
        },
      },
    },
  },

  -- Rich VS Code-style Bottom Status Bar (Git, Diagnostics, Overseer Build Status, DAP, LSP)
  {
    'nvim-lualine/lualine.nvim',
    event = 'VeryLazy',
    dependencies = { 'nvim-tree/nvim-web-devicons' },
    opts = function()
      local nvidia_lualine = {
        normal = {
          a = { bg = '#76B900', fg = '#0A0C0D', gui = 'bold' },
          b = { bg = '#1B2023', fg = '#E6EDF3' },
          c = { bg = '#15181A', fg = '#B0BAC4' },
        },
        insert = {
          a = { bg = '#6CB6FF', fg = '#0A0C0D', gui = 'bold' },
          b = { bg = '#1B2023', fg = '#E6EDF3' },
          c = { bg = '#15181A', fg = '#B0BAC4' },
        },
        visual = {
          a = { bg = '#E5C07B', fg = '#0A0C0D', gui = 'bold' },
          b = { bg = '#1B2023', fg = '#E6EDF3' },
          c = { bg = '#15181A', fg = '#B0BAC4' },
        },
        replace = {
          a = { bg = '#F85149', fg = '#E6EDF3', gui = 'bold' },
          b = { bg = '#1B2023', fg = '#E6EDF3' },
          c = { bg = '#15181A', fg = '#B0BAC4' },
        },
        command = {
          a = { bg = '#4FD1C5', fg = '#0A0C0D', gui = 'bold' },
          b = { bg = '#1B2023', fg = '#E6EDF3' },
          c = { bg = '#15181A', fg = '#B0BAC4' },
        },
        inactive = {
          a = { bg = '#0A0C0D', fg = '#7D8792' },
          b = { bg = '#0A0C0D', fg = '#7D8792' },
          c = { bg = '#0A0C0D', fg = '#7D8792' },
        },
      }

      local function lsp_clients()
        local clients = vim.lsp.get_clients { bufnr = 0 }
        if #clients == 0 then
          return ''
        end
        local names = {}
        for _, client in ipairs(clients) do
          table.insert(names, client.name)
        end
        return ' ' .. table.concat(names, ',')
      end

      local function dap_status()
        local ok, dap = pcall(require, 'dap')
        if not ok then
          return ''
        end
        local status = dap.status()
        if status == '' then
          return ''
        end
        return ' ' .. status
      end

      return {
        options = {
          theme = nvidia_lualine,
          globalstatus = true,
          component_separators = { left = '│', right = '│' },
          section_separators = { left = '', right = '' },
          disabled_filetypes = { statusline = { 'neo-tree' } },
        },
        sections = {
          lualine_a = { 'mode' },
          lualine_b = { 'branch', 'diff', 'diagnostics' },
          lualine_c = {
            { 'filename', path = 1, symbols = { modified = ' ●', readonly = ' ' } },
          },
          lualine_x = {
            { dap_status, color = { fg = '#A9F030', gui = 'bold' } },
            'overseer',
            { lsp_clients, color = { fg = '#4FD1C5' } },
            'filetype',
          },
          lualine_y = { 'progress' },
          lualine_z = { 'location' },
        },
      }
    end,
  },

  -- VS Code-style Interactive Breadcrumbs Winbar (src > kernels.cu > scale_kernel)
  {
    'Bekaboo/dropbar.nvim',
    event = 'VeryLazy',
    opts = {
      bar = {
        enable = function(buf, win, _)
          if
            not vim.api.nvim_buf_is_valid(buf)
            or not vim.api.nvim_win_is_valid(win)
            or vim.fn.win_gettype(win) ~= ''
            or vim.wo[win].winbar ~= ''
            or vim.bo[buf].buftype ~= ''
          then
            return false
          end
          local excluded_ft = {
            ['neo-tree'] = true,
            Trouble = true,
            trouble = true,
            OverseerList = true,
            toggleterm = true,
            ['grug-far'] = true,
            ['dap-repl'] = true,
            dapui_scopes = true,
            dapui_breakpoints = true,
            dapui_stacks = true,
            dapui_watches = true,
            dapui_console = true,
          }
          return not excluded_ft[vim.bo[buf].filetype]
        end,
      },
    },
    keys = {
      {
        '<leader>;',
        function()
          require('dropbar.api').pick()
        end,
        desc = 'Pick Breadcrumb Symbol (Winbar)',
      },
    },
  },

  -- Unified IDE Diagnostics / References / Symbols / Quickfix Panel (VS Code Problems)
  {
    'folke/trouble.nvim',
    cmd = 'Trouble',
    opts = {
      focus = true,
    },
    keys = {
      { '<leader>xx', '<cmd>Trouble diagnostics toggle<cr>', desc = 'Workspace Diagnostics (Trouble)' },
      { '<leader>xX', '<cmd>Trouble diagnostics toggle filter.buf=0<cr>', desc = 'Buffer Diagnostics (Trouble)' },
      { '<leader>cs', '<cmd>Trouble symbols toggle focus=false<cr>', desc = 'Document [S]ymbols (Trouble)' },
      { '<leader>cl', '<cmd>Trouble lsp toggle focus=false win.position=right<cr>', desc = 'LSP Definitions / References (Trouble)' },
      { '<leader>xL', '<cmd>Trouble loclist toggle<cr>', desc = 'Location List (Trouble)' },
      { '<leader>xQ', '<cmd>Trouble qflist toggle<cr>', desc = 'Quickfix List (Trouble)' },
    },
  },

  -- Sticky function / kernel / class / namespace header at top of screen
  {
    'nvim-treesitter/nvim-treesitter-context',
    event = 'VeryLazy',
    opts = {
      enable = true,
      max_lines = 4,
      trim_scope = 'outer',
    },
    keys = {
      {
        '<leader>tc',
        function()
          require('treesitter-context').toggle()
        end,
        desc = '[T]oggle Treesitter [C]ontext',
      },
    },
  },

  -- Integrated terminal (floating or bottom split) for builds, profilers & cuda-gdb CLI
  {
    'akinsho/toggleterm.nvim',
    version = '*',
    opts = {
      size = function(term)
        if term.direction == 'horizontal' then
          return 15
        elseif term.direction == 'vertical' then
          return math.floor(vim.o.columns * 0.45)
        end
      end,
      open_mapping = [[<C-\>]],
      direction = 'horizontal',
      shade_terminals = true,
      float_opts = {
        border = 'curved',
      },
    },
    keys = {
      { '<C-\\>', '<cmd>ToggleTerm<cr>', desc = 'Toggle Integrated Terminal' },
      { '<leader>tt', '<cmd>ToggleTerm direction=float<cr>', desc = '[T]oggle Floating [T]erminal' },
    },
  },

  -- VS Code-style Integrated Build & Task Runner (Makefile, .vscode/tasks.json, CMake, shell)
  -- Parses GCC, Clang & NVCC compiler errors into Quickfix & Diagnostics automatically.
  {
    'stevearc/overseer.nvim',
    cmd = {
      'OverseerToggle',
      'OverseerOpen',
      'OverseerClose',
      'OverseerRun',
      'OverseerShell',
      'OverseerTaskAction',
      'MakeBuild',
      'SmartBuild',
      'OverseerRestartLast',
      'OverseerWatchLast',
    },
    opts = {
      dap = true,
      task_list = {
        direction = 'bottom',
        min_height = 12,
        max_height = 20,
        default_detail = 1,
      },
      component_aliases = {
        default = {
          'on_exit_set_status',
          'on_complete_notify',
          { 'on_complete_dispose', require_view = { 'SUCCESS', 'FAILURE' } },
          {
            'on_output_quickfix',
            items_only = true,
            open_on_exit = 'failure',
            set_diagnostics = true,
            close = true,
          },
        },
      },
    },
    config = function(_, opts)
      local overseer = require 'overseer'
      overseer.setup(opts)

      local function find_makefile_dir()
        local file = vim.api.nvim_buf_get_name(0)
        local start_dir = (file ~= '' and vim.fs.dirname(file)) or vim.fn.getcwd()
        local found = vim.fs.find({ 'Makefile', 'makefile', 'GNUmakefile' }, {
          upward = true,
          type = 'file',
          path = start_dir,
        })[1]
        return found and vim.fs.dirname(found) or nil
      end

      local function run_make_task(target)
        local cwd = find_makefile_dir() or vim.fn.getcwd()
        local cmd = { 'make' }
        if target and target ~= '' then
          vim.list_extend(cmd, vim.split(target, '%s+', { trimempty = true }))
        end
        local task = overseer.new_task {
          name = table.concat(cmd, ' '),
          cmd = cmd,
          cwd = cwd,
        }
        task:start()
        return task
      end

      -- :MakeBuild [target] -> Run make inside Overseer (no external terminal needed!)
      vim.api.nvim_create_user_command('MakeBuild', function(cmd_opts)
        run_make_task(cmd_opts.args)
      end, { nargs = '*', desc = 'Build with make inside Neovim (Overseer + Quickfix)' })

      -- :SmartBuild -> Runs make if Makefile exists, else CMakeBuild if CMakeLists.txt exists, else OverseerRun
      vim.api.nvim_create_user_command('SmartBuild', function()
        local file = vim.api.nvim_buf_get_name(0)
        local start_dir = (file ~= '' and vim.fs.dirname(file)) or vim.fn.getcwd()
        local has_cmake = vim.fs.find('CMakeLists.txt', { upward = true, type = 'file', path = start_dir })[1]
        local make_dir = find_makefile_dir()
        if make_dir and not has_cmake then
          run_make_task ''
        elseif has_cmake then
          vim.cmd 'CMakeBuild'
        elseif make_dir then
          run_make_task ''
        else
          vim.cmd 'OverseerRun'
        end
      end, { desc = 'Smart IDE Build (auto-detects Makefile vs CMake)' })

      -- :OverseerRestartLast -> Re-run the most recent build/task with one keystroke
      vim.api.nvim_create_user_command('OverseerRestartLast', function()
        local tasks = overseer.list_tasks { recent_first = true }
        if vim.tbl_isempty(tasks) then
          vim.notify('No previous Overseer tasks — opening task picker', vim.log.levels.INFO)
          vim.cmd 'OverseerRun'
        else
          overseer.run_action(tasks[1], 'restart')
        end
      end, { desc = 'Restart most recent Overseer build task' })

      -- :OverseerWatchLast -> Toggle auto-rebuild on save for the most recent task
      vim.api.nvim_create_user_command('OverseerWatchLast', function()
        local tasks = overseer.list_tasks { recent_first = true }
        if vim.tbl_isempty(tasks) then
          vim.notify('Run a build task first (<leader>bm or <leader>bR) before watching', vim.log.levels.WARN)
        else
          overseer.run_action(tasks[1], 'watch')
          vim.notify('Watching & auto-rebuilding on save: ' .. tasks[1].name, vim.log.levels.INFO)
        end
      end, { desc = 'Watch & auto-rebuild most recent Overseer task on save' })
    end,
    keys = {
      { '<F7>', '<cmd>SmartBuild<cr>', desc = 'Build: Smart Project Build (Make / CMake)' },
      { '<leader>bm', '<cmd>MakeBuild<cr>', desc = '[B]uild: Run [M]ake (Overseer + Quickfix)' },
      { '<leader>bM', '<cmd>OverseerRun<cr>', desc = '[B]uild: Pick [M]ake Target / Task' },
      { '<leader>bR', '<cmd>OverseerRun<cr>', desc = '[B]uild: [R]un Task (Makefile / tasks.json)' },
      { '<leader>ba', '<cmd>OverseerRestartLast<cr>', desc = '[B]uild: Re-run Last Task ([A]gain)' },
      { '<leader>bw', '<cmd>OverseerWatchLast<cr>', desc = '[B]uild: [W]atch & Auto-Rebuild on Save' },
      { '<leader>bo', '<cmd>OverseerToggle<cr>', desc = '[B]uild: Toggle [O]verseer Output Panel' },
      { '<leader>bx', '<cmd>OverseerTaskAction<cr>', desc = '[B]uild: Task Actions (Stop/Open/Dispose)' },
      { '<leader>b$', '<cmd>OverseerShell<cr>', desc = '[B]uild: Run Shell Command in Overseer' },
    },
  },

  -- VS Code-style Project-Wide Search & Replace (Ctrl+Shift+H)
  {
    'MagicDuck/grug-far.nvim',
    cmd = 'GrugFar',
    opts = {
      headerMaxWidth = 80,
    },
    keys = {
      {
        '<leader>sR',
        function()
          require('grug-far').open { transient = true }
        end,
        mode = { 'n', 'v' },
        desc = '[S]earch & [R]eplace across workspace (GrugFar)',
      },
      {
        '<leader>sW',
        function()
          require('grug-far').open {
            transient = true,
            prefills = { search = vim.fn.expand '<cword>' },
          }
        end,
        desc = '[S]earch & Replace current [W]ord across workspace',
      },
      {
        '<leader>sW',
        function()
          require('grug-far').with_visual_selection { transient = true }
        end,
        mode = 'v',
        desc = '[S]earch & Replace selection across workspace',
      },
    },
  },

  -- VS Code-style Source Control Multi-File Diff & File History
  {
    'sindrets/diffview.nvim',
    cmd = { 'DiffviewOpen', 'DiffviewClose', 'DiffviewToggleFiles', 'DiffviewFocusFiles', 'DiffviewFileHistory' },
    dependencies = { 'nvim-tree/nvim-web-devicons' },
    opts = {
      enhanced_diff_hl = true,
    },
    keys = {
      { '<leader>gd', '<cmd>DiffviewOpen<cr>', desc = '[G]it: Open [D]iffview (Workspace)' },
      { '<leader>gh', '<cmd>DiffviewFileHistory %<cr>', desc = '[G]it: Current File [H]istory' },
      { '<leader>gH', '<cmd>DiffviewFileHistory<cr>', desc = '[G]it: Repo Commit [H]istory' },
      { '<leader>gq', '<cmd>DiffviewClose<cr>', desc = '[G]it: Close Diffview' },
    },
  },

  -- VS Code-style Inline Merge Conflict Resolution (co=ours, ct=theirs, cb=both, c0=none, ]x/[x=next/prev)
  {
    'akinsho/git-conflict.nvim',
    version = '*',
    event = 'BufReadPre',
    opts = {
      default_mappings = true,
      default_commands = true,
      disable_diagnostics = false,
      list_opener = 'copen',
    },
    keys = {
      { '<leader>gx', '<cmd>GitConflictListQf<cr>', desc = '[G]it: List Merge Conflicts (Quickfix)' },
    },
  },

  -- Interactive Full Git UI (Magit-style staging, commits, branches, rebasing, cherry-pick, stash)
  {
    'NeogitOrg/neogit',
    cmd = 'Neogit',
    dependencies = {
      'nvim-lua/plenary.nvim',
      'sindrets/diffview.nvim',
      'nvim-telescope/telescope.nvim',
    },
    opts = {
      integrations = {
        diffview = true,
        telescope = true,
      },
    },
    keys = {
      { '<leader>gg', '<cmd>Neogit<cr>', desc = '[G]it: Open Neo[g]it Status UI' },
      { '<leader>gC', '<cmd>Neogit commit<cr>', desc = '[G]it: [C]ommit (Neogit)' },
    },
  },

  -- Fast 2-keystroke jump motion across visible code & Treesitter nodes
  {
    'folke/flash.nvim',
    event = 'VeryLazy',
    opts = {},
    keys = {
      { 's', mode = { 'n', 'x', 'o' }, function() require('flash').jump() end, desc = 'Flash Jump' },
      { 'S', mode = { 'n', 'x', 'o' }, function() require('flash').treesitter() end, desc = 'Flash Treesitter Select' },
      { 'r', mode = 'o', function() require('flash').remote() end, desc = 'Remote Flash' },
      { 'R', mode = { 'o', 'x' }, function() require('flash').treesitter_search() end, desc = 'Flash Treesitter Search' },
      { '<C-s>', mode = { 'c' }, function() require('flash').toggle() end, desc = 'Toggle Flash Search' },
    },
  },

  -- One-keystroke Doxygen / Docstring generator (/** @brief ... @param ... @return ... */)
  {
    'danymat/neogen',
    cmd = 'Neogen',
    dependencies = { 'nvim-treesitter/nvim-treesitter' },
    opts = {
      snippet_engine = 'luasnip',
      languages = {
        c = { template = { annotation_convention = 'doxygen' } },
        cpp = { template = { annotation_convention = 'doxygen' } },
        cuda = { template = { annotation_convention = 'doxygen' } },
      },
    },
    keys = {
      { '<leader>cD', '<cmd>Neogen<cr>', desc = '[C]ode: Generate [D]oxygen Docstring' },
    },
  },

  -- VS Code-style Smart Code Folding (LSP + Treesitter with line count badge & peek)
  {
    'kevinhwang91/nvim-ufo',
    event = 'BufReadPost',
    dependencies = { 'kevinhwang91/promise-async' },
    keys = {
      { 'zR', function() require('ufo').openAllFolds() end, desc = 'Open all folds' },
      { 'zM', function() require('ufo').closeAllFolds() end, desc = 'Close all folds' },
      {
        'zK',
        function()
          local winid = require('ufo').peekFoldedLinesUnderCursor()
          if not winid then
            vim.lsp.buf.hover()
          end
        end,
        desc = 'Peek folded code (or LSP hover)',
      },
    },
    opts = {
      provider_selector = function(_, filetype, buftype)
        if buftype ~= '' or filetype == '' then
          return ''
        end
        return { 'treesitter', 'indent' }
      end,
      fold_virt_text_handler = function(virtText, lnum, endLnum, width, truncate)
        local newVirtText = {}
        local suffix = (' 󰁂 %d lines '):format(endLnum - lnum)
        local sufWidth = vim.fn.strdisplaywidth(suffix)
        local targetWidth = width - sufWidth
        local curWidth = 0
        for _, chunk in ipairs(virtText) do
          local chunkText = chunk[1]
          local chunkWidth = vim.fn.strdisplaywidth(chunkText)
          if targetWidth > curWidth + chunkWidth then
            table.insert(newVirtText, chunk)
          else
            chunkText = truncate(chunkText, targetWidth - curWidth)
            local hlGroup = chunk[2]
            table.insert(newVirtText, { chunkText, hlGroup })
            chunkWidth = vim.fn.strdisplaywidth(chunkText)
            if curWidth + chunkWidth < targetWidth then
              suffix = suffix .. (' '):rep(targetWidth - curWidth - chunkWidth)
            end
            break
          end
          curWidth = curWidth + chunkWidth
        end
        table.insert(newVirtText, { suffix, 'UfoFoldedEllipsis' })
        return newVirtText
      end,
    },
  },

  -- VS Code-style Vertical Indent Guides & Active Scope Highlight
  {
    'lukas-reineke/indent-blankline.nvim',
    main = 'ibl',
    event = { 'BufReadPost', 'BufNewFile' },
    opts = {
      indent = { char = '│', tab_char = '│' },
      scope = { enabled = true, show_start = false, show_end = false },
      exclude = {
        filetypes = {
          'help',
          'lazy',
          'mason',
          'neo-tree',
          'Trouble',
          'trouble',
          'OverseerList',
          'toggleterm',
          'grug-far',
          'dap-repl',
          'dapui_scopes',
          'dapui_breakpoints',
          'dapui_stacks',
          'dapui_watches',
          'dapui_console',
        },
      },
    },
  },

  -- VS Code-style Workspace Session Auto-Save & Restore
  {
    'folke/persistence.nvim',
    event = 'BufReadPre',
    opts = {},
    keys = {
      { '<leader>qs', function() require('persistence').load() end, desc = '[Q]uit/Session: Restore workspace [S]ession' },
      { '<leader>ql', function() require('persistence').load { last = true } end, desc = '[Q]uit/Session: Restore [L]ast session' },
      { '<leader>qd', function() require('persistence').stop() end, desc = '[Q]uit/Session: [D]on\'t save session' },
    },
  },
}
