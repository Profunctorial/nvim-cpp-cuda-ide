-- Core IDE ergonomics: File Explorer, Diagnostics Panel, Sticky Context, Terminal, Task Runner
return {
  -- File Explorer (like VS Code / CLion sidebar)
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

  -- Unified IDE Diagnostics / References / Symbols / Quickfix panel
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
  -- Super useful when reading long CUDA kernels and nested loops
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

  -- Task runner (integrates with cmake-tools.nvim and custom build/sanitizer tasks)
  {
    'stevearc/overseer.nvim',
    opts = {},
    keys = {
      { '<leader>bo', '<cmd>OverseerToggle<cr>', desc = '[B]uild [O]verseer Task List' },
      { '<leader>bR', '<cmd>OverseerRun<cr>', desc = '[B]uild [R]un Task' },
    },
  },
}
