# Keybindings & Custom Commands Reference

**Leader key:** `<Space>` (both `<leader>` and `<localleader>`).  
Press `<Space>` and pause briefly in Neovim to browse all groups interactively via **which-key**, or press `<leader>sk` to fuzzy-search every active keybinding with Telescope.

---

## Core Editing, Windows & Terminal

| Mode | Keymap | Action |
|---|---|---|
| `n` | `<Esc>` | Clear search highlights |
| `n` | `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` | Move focus to Left / Down / Up / Right split window |
| `t` | `<Esc><Esc>` | Exit terminal mode back to Normal mode |
| `n` | `<C-\>` | Toggle integrated horizontal terminal (`toggleterm`) |
| `n` | `<leader>tt` | Toggle floating terminal (`toggleterm`) |
| `n` | `\` | Open/close Neo-tree file explorer revealed at current file |
| `n` | `<leader>e` | Toggle Neo-tree file explorer |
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

## Search & Navigation (`Telescope`)

| Mode | Keymap | Action |
|---|---|---|
| `n` | `<leader>sf` | Find files in workspace |
| `n` | `<leader>sg` | Live grep across workspace (`ripgrep`) |
| `n` | `<leader>sw` | Grep word under cursor |
| `n` | `<leader><leader>` | Switch between open buffers |
| `n` | `<leader>/` | Fuzzy search within current buffer |
| `n` | `<leader>sd` | Search diagnostics across workspace |
| `n` | `<leader>s.` | Search recently opened files |
| `n` | `<leader>sr` | Resume last Telescope picker |
| `n` | `<leader>sh` | Search Neovim help tags |
| `n` | `<leader>sk` | Search all keymaps |
| `n` | `<leader>ss` | Select built-in Telescope picker |
| `n` | `<leader>sn` | Search files inside Neovim config (`~/.config/nvim`) |

---

## LSP, C++ & CUDA (`clangd` + `clangd_extensions` + `conform`)

| Mode | Keymap | Action |
|---|---|---|
| `n` | `gd` or `grd` | Go to definition |
| `n` | `gr` or `grr` | Find references |
| `n` | `gI` or `gri` | Go to implementation |
| `n` | `gD` or `grD` | Go to declaration |
| `n` | `<leader>D` or `grt` | Go to type definition |
| `n` | `gO` | Document symbols (Telescope) |
| `n` | `gW` | Workspace symbols (Telescope) |
| `n` | `K` | Hover documentation (shows underlying types via `ShowAKA`) |
| `n` | `grn` or `<leader>cr` | Rename symbol across project |
| `n` / `x` | `gra` or `<leader>ca` | Code action (apply clang-tidy fix-its, add includes, etc.) |
| `n` / `v` | `<leader>f` | Format buffer (`clang-format` / `cmake-format` / `stylua`) |
| `n` | `<leader>ch` | **Switch Header / Source** (`.h`/`.hpp`/`.cuh` ↔ `.cpp`/`.cu`) |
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
| `n` | `<leader>q` | Open buffer diagnostics in location list |
| `n` | `<leader>xx` | Toggle workspace diagnostics panel (Trouble) |
| `n` | `<leader>xX` | Toggle current buffer diagnostics panel (Trouble) |
| `n` | `<leader>cs` | Toggle document symbols outline (Trouble) |
| `n` | `<leader>cl` | Toggle LSP definitions/references sidebar (Trouble) |
| `n` | `<leader>xL` | Toggle location list (Trouble) |
| `n` | `<leader>xQ` | Toggle quickfix list (Trouble) |

---

## Debugging (`nvim-dap` + `dap-ui` + `cuda-gdb` / `codelldb` / `gdb` / `lldb-dap`)

### Standard Debugger Controls

| Mode | Keymap | Action |
|---|---|---|
| `n` | `<F5>` or `<leader>dc` | Start / Continue debug session |
| `n` | `<F10>` or `<leader>dn` | Step Over (next) |
| `n` | `<F11>` or `<leader>di` | Step Into |
| `n` | `<F12>` or `<leader>do` | Step Out |
| `n` | `<F9>` or `<leader>db` | Toggle breakpoint |
| `n` | `<leader>dB` | Set conditional breakpoint (e.g. `threadIdx.x == 0 && blockIdx.x == 1`) |
| `n` | `<leader>dl` | Set logpoint (prints message without stopping) |
| `n` | `<leader>dr` | Run to cursor |
| `n` | `<leader>dR` | Restart debug session |
| `n` | `<leader>dx` | Terminate debug session |
| `n` | `<leader>du` | Toggle DAP UI (scopes, watches, stacks, breakpoints, REPL, console) |
| `n` / `v` | `<leader>de` | Evaluate expression under cursor / selection in floating window |
| `n` | `<leader>dp` | Hover preview variable value |

### CUDA-GDB GPU Inspection Keymaps & Commands

| Mode | Keymap | Command | Action |
|---|---|---|---|
| `n` | `<leader>dK` | `:CudaKernels` | Run `info cuda kernels` in active `cuda-gdb` session |
| `n` | `<leader>dT` | `:CudaThreads` | Run `info cuda threads` |
| `n` | `<leader>dW` | `:CudaWarps` | Run `info cuda warps` |
| `n` | `<leader>dL` | `:CudaLanes` | Run `info cuda lanes` |
| `n` | `<leader>dF` | `:CudaFocus [target]` | Switch GPU focus (e.g. `block (0,0,0) thread (0,0,0)`) |
| `n` | `<leader>dM` | `:CudaMemcheckToggle` | Toggle `set cuda memcheck on/off` inside `cuda-gdb` |
| `n` | `<leader>dG` | `:CudaGdbTerminal [bin]` | Open interactive `cuda-gdb` split terminal for raw SASS/registers |
| — | — | `:CudaGdbExec <cmd>` | Send any raw GDB/CUDA-GDB command to active DAP session |

---

## Static Analysis & CUDA Kernel Engineering Tools

| Mode | Keymap | Command | Action |
|---|---|---|---|
| `n` | `<leader>at` | `:ClangTidyFile` | Run standalone `clang-tidy` on current file → Trouble/Quickfix |
| `n` | `<leader>ac` | `:CppcheckProject` | Run project-wide `cppcheck` (`compile_commands.json`-aware) → Trouble/Quickfix |
| `n` | `<leader>as` | `:ClangStaticAnalyze` | Run Clang Static Analyzer (`clang++ --analyze`) → Trouble/Quickfix |
| `n` | `<leader>ai` | `:IwyuFile` | Run `include-what-you-use` on current file → scratch report |
| `n` | `<leader>ap` | `:CudaResourceUsage [sm_XX]` | Inspect NVCC `ptxas -v` registers/thread, shared mem, cmem & **lmem spills** |
| `n` | `<leader>aP` | `:CudaViewPtx [sm_XX]` | Compile current `.cu` to **PTX** and view in split |
| `n` | `<leader>aS` | `:CudaViewSass [sm_XX]` | Compile current `.cu` to cubin & view **SASS** with inline source (`nvdisasm -gi -c`) |
| `n` | `<leader>am` | `:CudaSanitizer memcheck` | Run NVIDIA `compute-sanitizer --tool memcheck` |
| `n` | `<leader>ar` | `:CudaSanitizer racecheck` | Run NVIDIA `compute-sanitizer --tool racecheck` (shared mem races) |
| `n` | `<leader>au` | `:CudaSanitizer initcheck` | Run NVIDIA `compute-sanitizer --tool initcheck` (uninitialized global mem) |
| `n` | `<leader>ay` | `:CudaSanitizer synccheck` | Run NVIDIA `compute-sanitizer --tool synccheck` (warp/barrier sync bugs) |
| `n` | `<leader>ab` | `:BearGenerate [cmd]` | Run `bear -- <build cmd>` to generate `compile_commands.json` |

---

## Build System (`cmake-tools.nvim` + `overseer.nvim`)

| Mode | Keymap | Command | Action |
|---|---|---|---|
| `n` | `<leader>bg` | `:CMakeGenerate` | Configure CMake (`-GNinja -DCMAKE_EXPORT_COMPILE_COMMANDS=1`) |
| `n` | `<leader>bb` | `:CMakeBuild` | Build active CMake target |
| `n` | `<leader>br` | `:CMakeRun` | Run active CMake target in terminal |
| `n` | `<leader>bd` | `:CMakeDebug` | Debug active CMake target via DAP |
| `n` | `<leader>bt` | `:CMakeSelectBuildType` | Select build type (`Debug`, `Release`, `RelWithDebInfo`, ...) |
| `n` | `<leader>bs` | `:CMakeSelectBuildTarget` | Select CMake build target |
| `n` | `<leader>bl` | `:CMakeSelectLaunchTarget` | Select CMake launch target |
| `n` | `<leader>bc` | `:CMakeClean` | Clean CMake build directory |
| `n` | `<leader>bo` | `:OverseerToggle` | Toggle Overseer task list |
| `n` | `<leader>bR` | `:OverseerRun` | Run an Overseer task |

---

## Git (`gitsigns.nvim`)

| Mode | Keymap | Action |
|---|---|---|
| `n` | `]c` / `[c` | Jump to next / previous git hunk |
| `n` | `<leader>hs` | Stage hunk under cursor |
| `n` | `<leader>hr` | Reset hunk under cursor |
| `n` | `<leader>hp` | Preview hunk diff inline |
| `n` | `<leader>hb` | Show full git blame for current line |
| `n` | `<leader>hd` | Diff current file against git index |
| `n` | `<leader>tb` | Toggle inline git blame virtual text |

---

## Feature Toggles (`<leader>t*`)

| Mode | Keymap | Action |
|---|---|---|
| `n` | `<leader>th` | Toggle LSP inlay hints (parameter names, deduced types) |
| `n` | `<leader>tf` | Toggle format-on-save (`conform.nvim`) |
| `n` | `<leader>tl` | Toggle automatic `cppcheck` lint on open/save |
| `n` | `<leader>tc` | Toggle sticky function/kernel context header (`treesitter-context`) |
| `n` | `<leader>tb` | Toggle inline git blame line |
| `n` | `<leader>tt` | Toggle floating terminal |
