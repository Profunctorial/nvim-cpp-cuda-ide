--[[
  Neovim IDE Configuration for C++ & CUDA (AI Inference Engineering)
  Architecture inspired by TJ DeVries' kickstart.nvim:
  - Core options, keymaps, autocommands, and foundational plugins live here.
  - Domain-specific IDE modules live in lua/custom/plugins/:
      * ide.lua      : File explorer (neo-tree), diagnostics panel (trouble), sticky context, terminal, task runner
      * lsp.lua      : clangd (C++/CUDA), clangd_extensions, neocmakelsp, blink.cmp, conform, cmake-tools
      * debug.lua    : nvim-dap + dap-ui + virtual-text with cuda-gdb (cpptools), codelldb, native gdb DAP, lldb-dap + CUDA-GDB helpers
      * analysis.lua : cppcheck (nvim-lint), clang-tidy, clang static analyzer, IWYU, NVCC PTXAS resource/spill inspector, PTX/SASS viewer, compute-sanitizer suite
--]]

-- Set <space> as the leader key (must happen before plugins are loaded)
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

-- Set to true if you use a Nerd Font in your terminal
vim.g.have_nerd_font = true

-- [[ Filetype detection for CUDA & PTX ]]
vim.filetype.add {
  extension = {
    cu = 'cuda',
    cuh = 'cuda',
    ptx = 'asm',
  },
}

-- [[ Setting options ]]
vim.o.number = true
vim.o.relativenumber = true
vim.o.mouse = 'a'
vim.o.showmode = false

-- Sync clipboard between OS and Neovim (scheduled for fast startup)
-- Automatically uses Neovim 0.11 native OSC 52 over SSH so yanking on remote GPU clusters
-- (H100/B200 boxes) copies directly to your local machine clipboard without X11 forwarding.
vim.schedule(function()
  if (vim.env.SSH_TTY or vim.env.SSH_CONNECTION) and not vim.env.DISPLAY and not vim.env.WAYLAND_DISPLAY then
    local ok, osc52 = pcall(require, 'vim.ui.clipboard.osc52')
    if ok then
      vim.g.clipboard = {
        name = 'OSC 52',
        copy = {
          ['+'] = osc52.copy '+',
          ['*'] = osc52.copy '*',
        },
        paste = {
          ['+'] = osc52.paste '+',
          ['*'] = osc52.paste '*',
        },
      }
    end
  end
  vim.o.clipboard = 'unnamedplus'
end)

vim.o.breakindent = true
vim.o.undofile = true
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.signcolumn = 'yes'
vim.o.updatetime = 250
vim.o.timeoutlen = 300
vim.o.splitright = true
vim.o.splitbelow = true

vim.o.list = true
vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }

vim.o.inccommand = 'split'
vim.o.cursorline = true
vim.o.scrolloff = 10
vim.o.confirm = true
vim.o.termguicolors = true
vim.o.laststatus = 3

-- Smart code folding defaults (powered by nvim-ufo)
vim.o.foldcolumn = '1'
vim.o.foldlevel = 99
vim.o.foldlevelstart = 99
vim.o.foldenable = true

-- Parse NVCC errors (file.cu(42): error: ...) alongside GCC/Clang/Make in :make & Overseer
vim.o.errorformat = '%f(%l): %t%*[^:]: %m,%f(%l): catastrophic %trror: %m,' .. vim.o.errorformat

-- C++/CUDA sensible default indentation (guess-indent adapts to existing files)
vim.o.expandtab = true
vim.o.shiftwidth = 4
vim.o.tabstop = 4
vim.o.softtabstop = 4

-- [[ Basic Keymaps ]]
vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>')

-- Diagnostic keymaps
vim.keymap.set('n', '<leader>xd', vim.diagnostic.setloclist, { desc = 'Open buffer [D]iagnostics in location list' })
vim.keymap.set('n', '[d', function()
  vim.diagnostic.jump { count = -1, float = true }
end, { desc = 'Go to previous [D]iagnostic' })
vim.keymap.set('n', ']d', function()
  vim.diagnostic.jump { count = 1, float = true }
end, { desc = 'Go to next [D]iagnostic' })
vim.keymap.set('n', '<leader>cd', vim.diagnostic.open_float, { desc = 'Show line [D]iagnostics' })

-- Exit terminal mode easily
vim.keymap.set('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })

-- Split navigation
vim.keymap.set('n', '<C-h>', '<C-w><C-h>', { desc = 'Move focus to the left window' })
vim.keymap.set('n', '<C-l>', '<C-w><C-l>', { desc = 'Move focus to the right window' })
vim.keymap.set('n', '<C-j>', '<C-w><C-j>', { desc = 'Move focus to the lower window' })
vim.keymap.set('n', '<C-k>', '<C-w><C-k>', { desc = 'Move focus to the upper window' })

-- [[ Autocommands ]]
vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking text',
  group = vim.api.nvim_create_augroup('kickstart-highlight-yank', { clear = true }),
  callback = function()
    vim.hl.on_yank()
  end,
})

-- Ensure proper commentstring and 4-space indentation for C/C++/CUDA buffers
vim.api.nvim_create_autocmd('FileType', {
  pattern = { 'c', 'cpp', 'cuda' },
  group = vim.api.nvim_create_augroup('cpp-cuda-settings', { clear = true }),
  callback = function()
    vim.bo.commentstring = '// %s'
    vim.bo.expandtab = true
    vim.bo.shiftwidth = 4
    vim.bo.tabstop = 4
    vim.bo.softtabstop = 4
  end,
})

-- [[ Install `lazy.nvim` plugin manager ]]
local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = 'https://github.com/folke/lazy.nvim.git'
  local out = vim.fn.system { 'git', 'clone', '--filter=blob:none', '--branch=stable', lazyrepo, lazypath }
  if vim.v.shell_error ~= 0 then
    error('Error cloning lazy.nvim:\n' .. out)
  end
end
vim.opt.rtp:prepend(lazypath)

-- [[ Configure and install plugins ]]
require('lazy').setup({
  -- Git signs in the gutter + hunk actions
  {
    'lewis6991/gitsigns.nvim',
    opts = {
      signs = {
        add = { text = '+' },
        change = { text = '~' },
        delete = { text = '_' },
        topdelete = { text = '‾' },
        changedelete = { text = '~' },
      },
      on_attach = function(bufnr)
        local gitsigns = require 'gitsigns'
        local function map(mode, l, r, opts)
          opts = opts or {}
          opts.buffer = bufnr
          vim.keymap.set(mode, l, r, opts)
        end

        map('n', ']c', function()
          if vim.wo.diff then
            vim.cmd.normal { ']c', bang = true }
          else
            gitsigns.nav_hunk 'next'
          end
        end, { desc = 'Jump to next git [c]hange' })

        map('n', '[c', function()
          if vim.wo.diff then
            vim.cmd.normal { '[c', bang = true }
          else
            gitsigns.nav_hunk 'prev'
          end
        end, { desc = 'Jump to previous git [c]hange' })

        map('n', '<leader>hs', gitsigns.stage_hunk, { desc = 'git [s]tage hunk' })
        map('n', '<leader>hr', gitsigns.reset_hunk, { desc = 'git [r]eset hunk' })
        map('n', '<leader>hp', gitsigns.preview_hunk, { desc = 'git [p]review hunk' })
        map('n', '<leader>hb', gitsigns.blame_line, { desc = 'git [b]lame line' })
        map('n', '<leader>hd', gitsigns.diffthis, { desc = 'git [d]iff against index' })
        map('n', '<leader>tb', gitsigns.toggle_current_line_blame, { desc = '[T]oggle git show [b]lame line' })
      end,
    },
  },

  -- Pending keybind helper (discover all IDE keymaps via <Space>)
  {
    'folke/which-key.nvim',
    event = 'VimEnter',
    opts = {
      delay = 200,
      icons = {
        mappings = vim.g.have_nerd_font,
      },
      spec = {
        { '<leader>a', group = '[A]nalysis & CUDA Tools' },
        { '<leader>b', group = '[B]uild / CMake / Buffers' },
        { '<leader>c', group = '[C]ode / C++ / CUDA' },
        { '<leader>d', group = '[D]ebug (CUDA-GDB / LLDB / GDB)' },
        { '<leader>g', group = '[G]it / Diffview' },
        { '<leader>h', group = 'Git [H]unk', mode = { 'n', 'v' } },
        { '<leader>n', group = '[N]eotest / Unit Tests' },
        { '<leader>q', group = '[Q]uit / Session' },
        { '<leader>s', group = '[S]earch & Replace' },
        { '<leader>t', group = '[T]oggle' },
        { '<leader>x', group = 'Diagnostics / Trouble' },
      },
    },
  },

  -- Fuzzy Finder (files, LSP symbols, live grep, diagnostics, help)
  {
    'nvim-telescope/telescope.nvim',
    event = 'VimEnter',
    dependencies = {
      'nvim-lua/plenary.nvim',
      {
        'nvim-telescope/telescope-fzf-native.nvim',
        build = 'make',
        cond = function()
          return vim.fn.executable 'make' == 1
        end,
      },
      { 'nvim-telescope/telescope-ui-select.nvim' },
      { 'nvim-tree/nvim-web-devicons', enabled = vim.g.have_nerd_font },
    },
    config = function()
      local actions = require 'telescope.actions'
      local open_with_trouble = function(...)
        return require('trouble.sources.telescope').open(...)
      end

      require('telescope').setup {
        defaults = {
          file_ignore_patterns = {
            '^%.git/',
            '^build/',
            '^%.cache/',
            '%.o$',
            '%.a$',
            '%.so$',
            '%.cubin$',
            '%.fatbin$',
          },
          mappings = {
            i = {
              ['<C-j>'] = actions.move_selection_next,
              ['<C-k>'] = actions.move_selection_previous,
              ['<C-q>'] = open_with_trouble,
            },
            n = {
              ['<C-q>'] = open_with_trouble,
            },
          },
        },
        extensions = {
          ['ui-select'] = {
            require('telescope.themes').get_dropdown(),
          },
        },
      }
      pcall(require('telescope').load_extension, 'fzf')
      pcall(require('telescope').load_extension, 'ui-select')

      local builtin = require 'telescope.builtin'
      vim.keymap.set('n', '<leader>sh', builtin.help_tags, { desc = '[S]earch [H]elp' })
      vim.keymap.set('n', '<leader>sk', builtin.keymaps, { desc = '[S]earch [K]eymaps' })
      vim.keymap.set('n', '<leader>sf', builtin.find_files, { desc = '[S]earch [F]iles' })
      vim.keymap.set('n', '<leader>ss', builtin.builtin, { desc = '[S]earch [S]elect Telescope' })
      vim.keymap.set('n', '<leader>sw', builtin.grep_string, { desc = '[S]earch current [W]ord' })
      vim.keymap.set('n', '<leader>sg', builtin.live_grep, { desc = '[S]earch by [G]rep' })
      vim.keymap.set('n', '<leader>sd', builtin.diagnostics, { desc = '[S]earch [D]iagnostics' })
      vim.keymap.set('n', '<leader>sr', builtin.resume, { desc = '[S]earch [R]esume' })
      vim.keymap.set('n', '<leader>s.', builtin.oldfiles, { desc = '[S]earch Recent Files' })
      vim.keymap.set('n', '<leader>so', builtin.lsp_document_symbols, { desc = '[S]earch Document [O]utline / Symbols' })
      vim.keymap.set('n', '<leader>sS', builtin.lsp_dynamic_workspace_symbols, { desc = '[S]earch Workspace [S]ymbols' })
      vim.keymap.set('n', '<leader>st', '<cmd>TodoTelescope<cr>', { desc = '[S]earch [T]ODO / FIXME Comments' })
      vim.keymap.set('n', '<leader>gs', builtin.git_status, { desc = '[G]it [S]tatus (Telescope)' })
      vim.keymap.set('n', '<leader>gc', builtin.git_commits, { desc = '[G]it [C]ommits (Telescope)' })
      vim.keymap.set('n', '<leader><leader>', builtin.buffers, { desc = '[ ] Find existing buffers' })

      vim.keymap.set('n', '<leader>/', function()
        builtin.current_buffer_fuzzy_find(require('telescope.themes').get_dropdown {
          winblend = 10,
          previewer = false,
        })
      end, { desc = '[/] Fuzzily search in current buffer' })

      vim.keymap.set('n', '<leader>s/', function()
        builtin.live_grep {
          grep_open_files = true,
          prompt_title = 'Live Grep in Open Files',
        }
      end, { desc = '[S]earch [/] in Open Files' })

      vim.keymap.set('n', '<leader>sn', function()
        builtin.find_files { cwd = vim.fn.stdpath 'config' }
      end, { desc = '[S]earch [N]eovim files' })
    end,
  },

  -- Lua LSP helper for Neovim config editing
  {
    'folke/lazydev.nvim',
    ft = 'lua',
    opts = {
      library = {
        { path = '${3rd}/luv/library', words = { 'vim%.uv' } },
      },
    },
  },

  -- Colorscheme: Custom NVIDIA C++/CUDA theme (colors/nvidia.lua)
  -- TokyoNight remains installed if you ever want to switch via :colorscheme tokyonight-night
  {
    'folke/tokyonight.nvim',
    lazy = true,
    opts = {
      styles = {
        comments = { italic = false },
      },
    },
  },

  -- Highlight TODO / FIXME / PERF / HACK / NOTE in comments
  {
    'folke/todo-comments.nvim',
    event = 'VimEnter',
    dependencies = { 'nvim-lua/plenary.nvim' },
    opts = { signs = false },
  },

  -- Collection of small, high-quality editing utilities
  {
    'echasnovski/mini.nvim',
    config = function()
      require('mini.ai').setup { n_lines = 500 }
      -- Use `gz*` prefix so `s` stays conflict-free for flash.nvim
      require('mini.surround').setup {
        mappings = {
          add = 'gza',
          delete = 'gzd',
          find = 'gzf',
          find_left = 'gzF',
          highlight = 'gzh',
          replace = 'gzr',
          update_n_lines = 'gzn',
        },
      }
      require('mini.pairs').setup()
      require('mini.bufremove').setup()
    end,
  },

  -- Treesitter: syntax highlighting, indentation & structural parsing for C++ / CUDA / CMake
  {
    'nvim-treesitter/nvim-treesitter',
    branch = 'master',
    build = ':TSUpdate',
    main = 'nvim-treesitter.configs',
    dependencies = {
      { 'nvim-treesitter/nvim-treesitter-textobjects', branch = 'master' },
    },
    opts = {
      ensure_installed = {
        'bash',
        'c',
        'cmake',
        'cpp',
        'cuda',
        'diff',
        'json',
        'lua',
        'luadoc',
        'make',
        'markdown',
        'markdown_inline',
        'python',
        'query',
        'vim',
        'vimdoc',
        'yaml',
      },
      auto_install = true,
      highlight = {
        enable = true,
      },
      indent = {
        enable = true,
      },
      incremental_selection = {
        enable = true,
        keymaps = {
          init_selection = '<C-space>',
          node_incremental = '<C-space>',
          scope_incremental = false,
          node_decremental = '<bs>',
        },
      },
      textobjects = {
        select = {
          enable = true,
          lookahead = true,
          keymaps = {
            ['af'] = { query = '@function.outer', desc = 'Select outer function / kernel' },
            ['if'] = { query = '@function.inner', desc = 'Select inner function / kernel' },
            ['ac'] = { query = '@class.outer', desc = 'Select outer class / struct' },
            ['ic'] = { query = '@class.inner', desc = 'Select inner class / struct' },
            ['aa'] = { query = '@parameter.outer', desc = 'Select outer parameter / argument' },
            ['ia'] = { query = '@parameter.inner', desc = 'Select inner parameter / argument' },
            ['al'] = { query = '@loop.outer', desc = 'Select outer loop' },
            ['il'] = { query = '@loop.inner', desc = 'Select inner loop' },
          },
        },
        move = {
          enable = true,
          set_jumps = true,
          goto_next_start = {
            [']f'] = { query = '@function.outer', desc = 'Next function / kernel start' },
            [']C'] = { query = '@class.outer', desc = 'Next class / struct start' },
            [']a'] = { query = '@parameter.inner', desc = 'Next parameter / argument' },
          },
          goto_next_end = {
            [']F'] = { query = '@function.outer', desc = 'Next function / kernel end' },
          },
          goto_previous_start = {
            ['[f'] = { query = '@function.outer', desc = 'Previous function / kernel start' },
            ['[C'] = { query = '@class.outer', desc = 'Previous class / struct start' },
            ['[a'] = { query = '@parameter.inner', desc = 'Previous parameter / argument' },
          },
          goto_previous_end = {
            ['[F'] = { query = '@function.outer', desc = 'Previous function / kernel end' },
          },
        },
        swap = {
          enable = true,
          swap_next = {
            ['<leader>c>'] = { query = '@parameter.inner', desc = '[C]ode: Swap parameter with next' },
          },
          swap_previous = {
            ['<leader>c<'] = { query = '@parameter.inner', desc = '[C]ode: Swap parameter with previous' },
          },
        },
      },
    },
  },

  -- Load modular IDE plugins from lua/custom/plugins/*.lua
  { import = 'custom.plugins' },
}, {
  ui = {
    icons = vim.g.have_nerd_font and {} or {
      cmd = '⌘',
      config = '🛠',
      event = '📅',
      ft = '📂',
      init = '⚙',
      keys = '🗝',
      plugin = '🔌',
      runtime = '💻',
      require = '🌙',
      source = '📄',
      start = '🚀',
      task = '📌',
      lazy = '💤 ',
    },
  },
})

-- Activate custom NVIDIA C++/CUDA colorscheme
vim.cmd.colorscheme 'nvidia'
