-- C++ / CUDA LSP, Completion, Formatting, and CMake IDE integration
return {
  -- Autocompletion (Kickstart modern standard: blink.cmp + LuaSnip)
  {
    'saghen/blink.cmp',
    event = 'VimEnter',
    version = '1.*',
    dependencies = {
      {
        'L3MON4D3/LuaSnip',
        version = '2.*',
        build = (function()
          if vim.fn.has 'win32' == 1 or vim.fn.executable 'make' == 0 then
            return
          end
          return 'make install_jsregexp'
        end)(),
        dependencies = {
          {
            'rafamadriz/friendly-snippets',
            config = function()
              require('luasnip.loaders.from_vscode').lazy_load()
            end,
          },
        },
        opts = {},
      },
      'folke/lazydev.nvim',
    },
    ---@module 'blink.cmp'
    ---@type blink.cmp.Config
    opts = {
      keymap = {
        preset = 'default',
        ['<CR>'] = { 'accept', 'fallback' },
        ['<Tab>'] = { 'snippet_forward', 'select_next', 'fallback' },
        ['<S-Tab>'] = { 'snippet_backward', 'select_prev', 'fallback' },
      },
      appearance = {
        nerd_font_variant = 'mono',
      },
      completion = {
        documentation = { auto_show = true, auto_show_delay_ms = 200 },
        ghost_text = { enabled = false },
      },
      sources = {
        default = { 'lsp', 'path', 'snippets', 'lazydev', 'buffer' },
        providers = {
          lazydev = { module = 'lazydev.integrations.blink', score_offset = 100 },
        },
      },
      snippets = { preset = 'luasnip' },
      fuzzy = { implementation = 'lua' },
      signature = { enabled = true },
    },
  },

  -- clangd_extensions: Header/Source switch, AST viewer, Type Hierarchy, Memory Usage
  {
    'p00f/clangd_extensions.nvim',
    ft = { 'c', 'cpp', 'cuda', 'objc', 'objcpp' },
    opts = {
      ast = {
        role_icons = {
          type = '🄣',
          declaration = '🄓',
          expression = 'charge',
          statement = ';',
          specifier = '🄢',
          ['template argument'] = '🆃',
        },
        kind_icons = {
          Compound = '🄲',
          Recovery = '🅁',
          TranslationUnit = '🅄',
          PackExpansion = '🄿',
          TemplateTypeParm = '🅃',
          TemplateTemplateParm = '🅃',
          TemplateParamObject = '🅃',
        },
      },
    },
  },

  -- Main LSP Configuration
  {
    'neovim/nvim-lspconfig',
    dependencies = {
      { 'mason-org/mason.nvim', opts = {} },
      'mason-org/mason-lspconfig.nvim',
      'WhoIsSethDaniel/mason-tool-installer.nvim',
      { 'j-hui/fidget.nvim', opts = {} },
      'saghen/blink.cmp',
    },
    config = function()
      -- Configure diagnostic presentation (Neovim 0.11 native)
      local function wrap_diagnostic_text(str, max_width)
        local out = {}
        for para in (str .. '\n'):gmatch '([^\n]*)\n' do
          local line = ''
          for word in para:gmatch '%S+' do
            if #word > max_width then
              if line ~= '' then
                table.insert(out, line)
                line = ''
              end
              for i = 1, #word, max_width do
                table.insert(out, word:sub(i, i + max_width - 1))
              end
            elseif line == '' then
              line = word
            elseif #line + 1 + #word <= max_width then
              line = line .. ' ' .. word
            else
              table.insert(out, line)
              line = word
            end
          end
          if line ~= '' then
            table.insert(out, line)
          end
        end
        return table.concat(out, '\n')
      end

      local function diagnostic_wrap_width(d)
        local min_avail = nil
        for _, win in ipairs(vim.api.nvim_list_wins()) do
          if vim.api.nvim_win_get_buf(win) == d.bufnr then
            local info = vim.fn.getwininfo(win)[1]
            local textoff = info and info.textoff or 6
            local avail = vim.api.nvim_win_get_width(win) - textoff - (d.col or 0) - 8
            if not min_avail or avail < min_avail then
              min_avail = avail
            end
          end
        end
        return math.max(20, min_avail or 72)
      end

      local virtual_lines_cfg = {
        format = function(diagnostic)
          local msg = diagnostic.source and (diagnostic.source .. ': ' .. diagnostic.message) or diagnostic.message
          return wrap_diagnostic_text(msg, diagnostic_wrap_width(diagnostic))
        end,
      }

      local virtual_text_cfg = {
        source = 'if_many',
        spacing = 2,
        format = function(diagnostic)
          return diagnostic.message
        end,
      }

      vim.diagnostic.config {
        severity_sort = true,
        float = { border = 'rounded', source = 'if_many' },
        underline = { severity = vim.diagnostic.severity.ERROR },
        signs = vim.g.have_nerd_font and {
          text = {
            [vim.diagnostic.severity.ERROR] = '󰅚 ',
            [vim.diagnostic.severity.WARN] = '󰀪 ',
            [vim.diagnostic.severity.INFO] = '󰋽 ',
            [vim.diagnostic.severity.HINT] = '󰌶 ',
          },
        } or {},
        virtual_text = false,
        virtual_lines = virtual_lines_cfg,
      }

      -- Re-wrap diagnostic virtual lines when splits open, close, or resize
      vim.api.nvim_create_autocmd('WinResized', {
        group = vim.api.nvim_create_augroup('diagnostic-virtual-lines-rewrap', { clear = true }),
        callback = function()
          if not vim.diagnostic.config().virtual_lines then
            return
          end
          local seen = {}
          for _, win in ipairs(vim.api.nvim_list_wins()) do
            local buf = vim.api.nvim_win_get_buf(win)
            if not seen[buf] and vim.api.nvim_buf_is_valid(buf) then
              seen[buf] = true
              if #vim.diagnostic.get(buf) > 0 then
                vim.diagnostic.show(nil, buf)
              end
            end
          end
        end,
      })

      vim.keymap.set('n', '<leader>td', function()
        local using_lines = vim.diagnostic.config().virtual_lines ~= false
        if using_lines then
          vim.diagnostic.config { virtual_lines = false, virtual_text = virtual_text_cfg }
          vim.notify 'Diagnostics: compact virtual_text'
        else
          vim.diagnostic.config { virtual_lines = virtual_lines_cfg, virtual_text = false }
          vim.notify 'Diagnostics: wrapped virtual_lines'
        end
      end, { desc = '[T]oggle [D]iagnostic virtual lines' })

      -- Keymaps attached whenever an LSP connects to a buffer
      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('kickstart-lsp-attach', { clear = true }),
        callback = function(event)
          local map = function(keys, func, desc, mode)
            mode = mode or 'n'
            vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
          end

          local telescope = require 'telescope.builtin'
          map('gd', telescope.lsp_definitions, '[G]oto [D]efinition')
          map('grd', telescope.lsp_definitions, '[G]oto [D]efinition')
          map('gr', telescope.lsp_references, '[G]oto [R]eferences')
          map('grr', telescope.lsp_references, '[G]oto [R]eferences')
          map('gI', telescope.lsp_implementations, '[G]oto [I]mplementation')
          map('gri', telescope.lsp_implementations, '[G]oto [I]mplementation')
          map('gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
          map('grD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
          map('<leader>D', telescope.lsp_type_definitions, 'Type [D]efinition')
          map('grt', telescope.lsp_type_definitions, '[G]oto [T]ype Definition')
          map('gO', telescope.lsp_document_symbols, 'Open Document Symbols')
          map('gW', telescope.lsp_dynamic_workspace_symbols, 'Open Workspace Symbols')
          map('grn', vim.lsp.buf.rename, '[R]e[n]ame Symbol')
          map('<leader>cr', vim.lsp.buf.rename, '[C]ode [R]ename')
          map('gra', vim.lsp.buf.code_action, '[G]oto Code [A]ction', { 'n', 'x' })
          map('<leader>ca', vim.lsp.buf.code_action, '[C]ode [A]ction', { 'n', 'x' })
          map('K', vim.lsp.buf.hover, 'Hover Documentation')

          local client = vim.lsp.get_client_by_id(event.data.client_id)

          -- Highlight symbol under cursor
          if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight, event.buf) then
            local highlight_augroup = vim.api.nvim_create_augroup('kickstart-lsp-highlight', { clear = false })
            vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
              buffer = event.buf,
              group = highlight_augroup,
              callback = vim.lsp.buf.document_highlight,
            })
            vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
              buffer = event.buf,
              group = highlight_augroup,
              callback = vim.lsp.buf.clear_references,
            })
            vim.api.nvim_create_autocmd('LspDetach', {
              group = vim.api.nvim_create_augroup('kickstart-lsp-detach', { clear = true }),
              callback = function(event2)
                vim.lsp.buf.clear_references()
                vim.api.nvim_clear_autocmds { group = 'kickstart-lsp-highlight', buffer = event2.buf }
              end,
            })
          end

          -- Enable inlay hints by default & provide toggle
          if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint, event.buf) then
            vim.lsp.inlay_hint.enable(true, { bufnr = event.buf })
            map('<leader>th', function()
              vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf }, { bufnr = event.buf })
            end, '[T]oggle Inlay [H]ints')
          end

          -- C++ / CUDA clangd-specific IDE actions
          if client and client.name == 'clangd' then
            map('<leader>ch', '<cmd>ClangdSwitchSourceHeader<cr>', 'Switch [H]eader / Source (.h/.cuh <-> .cpp/.cu)')
            map('<leader>cA', '<cmd>ClangdAST<cr>', 'View Clang [A]ST')
            map('<leader>ci', '<cmd>ClangdSymbolInfo<cr>', 'Show Symbol [I]nfo')
            map('<leader>ct', '<cmd>ClangdTypeHierarchy<cr>', 'Show [T]ype Hierarchy')
            map('<leader>cm', '<cmd>ClangdMemoryUsage<cr>', 'Show clangd [M]emory Usage')
          end
        end,
      })

      local capabilities = require('blink.cmp').get_lsp_capabilities()

      -- Install non-system LSPs, formatters & debug adapters via Mason
      -- Note: clangd (v21), clang-tidy, clang-format, cppcheck, iwyu, lldb-dap come from system apt
      require('mason-tool-installer').setup {
        ensure_installed = {
          'lua-language-server',
          'neocmakelsp',
          'stylua',
          'codelldb',
          'cpptools',
        },
        run_on_start = true,
      }

      -- System clangd (LLVM 21) configured for C++20 & CUDA (.cu / .cuh)
      local clangd_caps = vim.deepcopy(capabilities)
      clangd_caps.offsetEncoding = { 'utf-16' }

      vim.lsp.config('clangd', {
        cmd = {
          'clangd',
          '--background-index',
          '--clang-tidy',
          '--header-insertion=iwyu',
          '--completion-style=detailed',
          '--function-arg-placeholders',
          '--fallback-style=llvm',
          '--all-scopes-completion',
          '--pch-storage=memory',
          '--query-driver=/usr/bin/g++,/usr/bin/gcc,/usr/bin/clang++,/usr/bin/clang,/usr/bin/nvcc,/usr/local/cuda*/bin/nvcc',
        },
        filetypes = { 'c', 'cpp', 'objc', 'objcpp', 'cuda' },
        root_markers = {
          '.clangd',
          '.clang-tidy',
          '.clang-format',
          'compile_commands.json',
          'compile_flags.txt',
          'CMakeLists.txt',
          '.git',
        },
        capabilities = clangd_caps,
        init_options = {
          usePlaceholders = true,
          completeUnimported = true,
          clangdFileStatus = true,
        },
      })

      -- CMake LSP
      vim.lsp.config('neocmake', {
        capabilities = capabilities,
      })

      -- Lua LSP (for Neovim config)
      vim.lsp.config('lua_ls', {
        capabilities = capabilities,
        settings = {
          Lua = {
            completion = { callSnippet = 'Replace' },
            diagnostics = { disable = { 'missing-fields' } },
          },
        },
      })

      vim.lsp.enable { 'clangd', 'neocmake', 'lua_ls' }
    end,
  },

  -- Autoformatting (clang-format for C/C++/CUDA, cmake-format for CMake, stylua for Lua)
  {
    'stevearc/conform.nvim',
    event = { 'BufWritePre' },
    cmd = { 'ConformInfo' },
    keys = {
      {
        '<leader>f',
        function()
          require('conform').format { async = true, lsp_format = 'fallback' }
        end,
        mode = '',
        desc = '[F]ormat buffer',
      },
      {
        '<leader>tf',
        function()
          vim.g.disable_autoformat = not vim.g.disable_autoformat
          vim.notify('Format on save: ' .. (vim.g.disable_autoformat and 'OFF' or 'ON'))
        end,
        desc = '[T]oggle [F]ormat on save',
      },
    },
    opts = {
      notify_on_error = false,
      format_on_save = function(bufnr)
        if vim.g.disable_autoformat then
          return nil
        end
        return {
          timeout_ms = 500,
          lsp_format = 'fallback',
        }
      end,
      formatters_by_ft = {
        c = { 'clang-format' },
        cpp = { 'clang-format' },
        cuda = { 'clang-format' },
        cmake = { 'cmake_format' },
        lua = { 'stylua' },
      },
    },
  },

  -- CMake IDE integration (configure, build, run, debug, auto-link compile_commands.json)
  {
    'Civitasv/cmake-tools.nvim',
    dependencies = { 'nvim-lua/plenary.nvim', 'stevearc/overseer.nvim' },
    ft = { 'c', 'cpp', 'cuda', 'cmake' },
    cmd = {
      'CMakeGenerate',
      'CMakeBuild',
      'CMakeRun',
      'CMakeDebug',
      'CMakeSelectBuildType',
      'CMakeSelectBuildTarget',
      'CMakeSelectLaunchTarget',
      'CMakeClean',
    },
    opts = {
      cmake_command = 'cmake',
      cmake_regenerate_on_save = false,
      cmake_generate_options = { '-GNinja', '-DCMAKE_EXPORT_COMPILE_COMMANDS=1' },
      cmake_build_directory = 'build/${variant:buildType}',
      cmake_soft_link_compile_commands = true,
      cmake_compile_commands_from_lsp = false,
      cmake_dap_configuration = {
        name = 'CMake Debug (codelldb)',
        type = 'codelldb',
        request = 'launch',
        stopOnEntry = false,
        runInTerminal = false,
      },
      cmake_executor = {
        name = 'quickfix',
        opts = {
          show = 'only_on_error',
          position = 'belowright',
          size = 12,
        },
      },
      cmake_runner = {
        name = 'toggleterm',
        opts = {
          direction = 'horizontal',
          close_on_exit = false,
          auto_scroll = true,
        },
      },
    },
    keys = {
      { '<leader>bg', '<cmd>CMakeGenerate<cr>', desc = '[B]uild: CMake [G]enerate' },
      { '<leader>bb', '<cmd>CMakeBuild<cr>', desc = '[B]uild: CMake [B]uild' },
      { '<leader>br', '<cmd>CMakeRun<cr>', desc = '[B]uild: CMake [R]un' },
      { '<leader>bd', '<cmd>CMakeDebug<cr>', desc = '[B]uild: CMake [D]ebug' },
      { '<leader>bt', '<cmd>CMakeSelectBuildType<cr>', desc = '[B]uild: Select Build [T]ype' },
      { '<leader>bs', '<cmd>CMakeSelectBuildTarget<cr>', desc = '[B]uild: Select Build Target' },
      { '<leader>bl', '<cmd>CMakeSelectLaunchTarget<cr>', desc = '[B]uild: Select [L]aunch Target' },
      { '<leader>bc', '<cmd>CMakeClean<cr>', desc = '[B]uild: CMake [C]lean' },
    },
  },
}
