# nvim-cpp-cuda-ide

A modular, reproducible **Neovim 0.11+ VS Code-like IDE configuration for C++ & CUDA AI Inference Engineering**, inspired by TJ DeVries' [`kickstart.nvim`](https://github.com/nvim-lua/kickstart.nvim).

Built for writing, building, debugging, and optimizing high-performance C++20 and CUDA kernels (PyTorch/vLLM/TensorRT custom ops, CUTLASS, standalone CUDA engines).

---

## Quick Install (Ubuntu / Debian / Linux Mint / GPU Cloud Boxes)

```bash
git clone https://github.com/Profunctorial/nvim-cpp-cuda-ide.git ~/nvim-cpp-cuda-ide
cd ~/nvim-cpp-cuda-ide
./install.sh
```

`install.sh` automatically:
1. Installs system packages (`neovim`, `clangd`, `clang-tidy`, `clang-format`, `cppcheck`, `iwyu`, `lldb`, `gdb`, `bear`, `ripgrep`, `fd-find`, `tree-sitter-cli`, `cmake`, `ninja-build`, `cmake-format`, `ccache`, `mold`).
2. Symlinks `nvim/` → `~/.config/nvim`, `config/.clang-tidy` → `~/.clang-tidy`, and `config/.clang-format` → `~/.clang-format` (backing up any existing files).
3. Auto-detects your machine's **CUDA toolkit path** (`/usr/local/cuda` or `/usr/lib/cuda`) and **GPU compute capability** (`nvidia-smi` → `sm_61`, `sm_86`, `sm_89`, `sm_90`, etc.) to generate `~/.config/clangd/config.yaml`.
4. Headlessly syncs all `lazy.nvim` plugins, Treesitter grammars (`c`, `cpp`, `cuda`, `cmake`, ...), and Mason tools (`codelldb`, `cpptools` / `OpenDebugAD7`, `neocmakelsp`, `lua-language-server`, `stylua`).

### Useful `install.sh` flags
```bash
# Already have system tools / running inside a container without sudo:
./install.sh --skip-apt

# Override target GPU architecture (e.g. targeting H100 from a laptop):
./install.sh --cuda-arch sm_90

# Copy files instead of symlinking to this repo:
./install.sh --copy
```

---

## What's Included

### Repository Layout
```text
.
├── install.sh                         # One-command reproducible installer
├── KEYBINDINGS.md                     # Complete keybinding & custom command reference
├── scripts/
│   └── new-cpp-cuda-project           # CLI scaffolder (installed to ~/.local/bin)
├── templates/
│   └── cpp-cuda-project/              # Ready-to-use C++20/CUDA starter project template
├── nvim/
│   ├── init.lua                       # Kickstart core: options, NVCC errorformat, Telescope, Treesitter, Which-Key, Mini
│   ├── lazy-lock.json                 # Pinned plugin revisions
│   ├── colors/nvidia.lua              # Custom NVIDIA dark theme (#76B900)
│   ├── scripts/cuda_gdb_dap.py        # Native GDB/MI2 DAP adapter for NVIDIA cuda-gdb
│   └── lua/custom/plugins/
│       ├── ide.lua                    # neo-tree, bufferline, lualine, dropbar, trouble, overseer, grug-far, diffview, nvim-ufo, ibl, persistence, toggleterm
│       ├── lsp.lua                    # clangd (C++/CUDA), clangd_extensions, smart Header/Source switch, blink.cmp, conform, cmake-tools
│       ├── debug.lua                  # nvim-dap + dap-ui + nvim-dap-virtual-text (native cuda-gdb, codelldb, gdb DAP, lldb-dap)
│       └── analysis.lua               # cppcheck, clang-tidy, Clang Static Analyzer, IWYU, ptxas/PTX/SASS, compute-sanitizer
└── config/
    ├── .clang-tidy                    # Inference-tuned C++/CUDA clang-tidy defaults
    ├── .clang-format                  # LLVM-based C++20/CUDA format style
    └── clangd/config.yaml.template    # Strips NVCC-only flags from compile_commands.json for clean CUDA LSP
```

### Core IDE Capabilities
- **VS Code-like Workbench & Navigation**:
  - **File Explorer** (`neo-tree.nvim`), **Open Editor Tabs** with LSP diagnostic badges (`bufferline.nvim`), **Interactive Breadcrumbs Winbar** (`dropbar.nvim`), **Rich Status Bar** with live build/DAP/LSP/Git status (`lualine.nvim`), **Smart Code Folding** with line-count badges & peek (`nvim-ufo`), **Indent & Active Scope Guides** (`indent-blankline.nvim`), and **Workspace Session Restore** (`persistence.nvim`).
  - **Fuzzy Finder (`telescope.nvim` + `fzf-native`)** for files, live grep, open buffers, document/workspace symbols, diagnostics, TODOs, and Git status/commits — plus **Project-Wide Search & Replace** (`grug-far.nvim`, like VS Code `Ctrl+Shift+H`) and **Multi-File Git Diff & File History** (`diffview.nvim`).
- **Integrated Build & Tasks (`overseer.nvim` + `cmake-tools.nvim`)**:
  - Run `make`, pick any `Makefile` target, execute `.vscode/tasks.json` tasks, or build with CMake **directly inside Neovim** (`<F7>` Smart Build, `<leader>bm` Make, `<leader>bM` target picker, `<leader>bw` watch & auto-rebuild on save).
  - Automatic GCC, Clang, and **NVCC** compiler error parsing into Quickfix (`<leader>xQ`) and inline Diagnostics, with live build status in the status bar.
- **C++ & CUDA LSP (`clangd` + `clangd_extensions`)**: Full `.cu` / `.cuh` support with NVCC flag stripping, live `clang-tidy`, inlay hints, IWYU header insertion, smart `.h/.hpp/.cuh` ↔ `.cpp/.cc/.cu` switching (`<leader>ch` / `<A-o>`, with `src/`↔`include/` fallback when `compile_commands.json` is absent), AST, and type hierarchy.
- **Full GPU + Host Debugging (`nvim-dap` + `dap-ui` + `nvim-dap-virtual-text`)**:
  - Dedicated **`cuda-gdb` DAP adapter** (`nvim/scripts/cuda_gdb_dap.py`) — host + `__global__` device breakpoints, conditional breakpoints (`threadIdx.x == 0`), inline variable values via **`nvim-dap-virtual-text`** in both C++ and CUDA kernels, optional break-on-kernel-launch, attach to Python/PyTorch/vLLM PIDs, plus live GPU inspection commands (`info cuda kernels/threads/warps/lanes`, block/thread focus switching).
  - `codelldb` (fast native LLDB for C++), native GNU `gdb` 17+ DAP, and system `lldb-dap`.
- **Static & Dynamic Analysis for AI Inference Engineers**:
  - Continuous **`clang-tidy`** (via `clangd`) + live **`cppcheck`** (`nvim-lint`, CUDA-aware so `<<<grid, block>>>` causes zero false positives).
  - On-demand **Clang Static Analyzer** (`clang++ --analyze`) and **Include-What-You-Use (`iwyu`)**.
  - **NVCC `ptxas -v` Resource & Register-Spill Inspector** (`registers/thread`, shared memory, constant memory, `lmem` spills).
  - **Godbolt-style PTX & Inline-Source SASS Disassembly Viewers** (`nvcc --ptx`, `nvdisasm -gi -c`).
  - **NVIDIA `compute-sanitizer` Suite** (`memcheck`, `racecheck`, `initcheck`, `synccheck`).
  - **`bear`** integration (`<leader>ab`) for generating `compile_commands.json` on `Makefile` projects.

---

## Starter C++ / CUDA Project Template

A complete, ready-to-build C++20 + CUDA project template lives in [`templates/cpp-cuda-project/`](./templates/cpp-cuda-project/) with:
- `CMakeLists.txt` + `CMakePresets.json` (`debug` with `-G`, `relwithdebinfo` with `-O3 -lineinfo`, `release`, and host `asan` + UBSan, auto-linking `compile_commands.json`)
- `.clangd`, `.clang-tidy`, `.clang-format`, `.gitignore`, and a convenience `Makefile`
- Starter `include/kernels.cuh`, `src/kernels.cu`, and `src/main.cpp` with `CUDA_CHECK`

### Create a new project locally (after `./install.sh`)
```bash
new-cpp-cuda-project my_kernel --configure
cd my_kernel
make run
nvim src/kernels.cu
```

### Or copy just the template on any machine
```bash
git clone --depth 1 --filter=blob:none --sparse https://github.com/Profunctorial/nvim-cpp-cuda-ide.git my_kernel
cd my_kernel
git sparse-checkout set templates/cpp-cuda-project
mv templates/cpp-cuda-project/* templates/cpp-cuda-project/.[!.]* . && rm -rf templates .git
```

---

## Keybinding Quick Reference (`<leader>` = `Space`)

> See **[KEYBINDINGS.md](./KEYBINDINGS.md)** for the full reference including all Telescope, completion, navigation, tabs, folding, Git, toggle, and custom command bindings.

| Category | Keymap | Action |
|---|---|---|
| **Telescope & Search** | `<leader>sf` / `<leader>sg` / `<leader>sw` | Find Files / Live Grep / Grep Word Under Cursor |
| | `<leader><leader>` / `<leader>/` / `<leader>s/` | Open Buffers / Search Current Buffer / Grep Open Files |
| | `<leader>so` / `<leader>sS` / `<leader>st` | Document Symbols / Workspace Symbols / Search TODOs |
| | `<leader>sd` / `<leader>s.` / `<leader>sr` / `<leader>sk` | Search Diagnostics / Recent Files / Resume / Keymaps |
| | `<leader>sR` / `<leader>sW` | **Workspace Search & Replace** (`grug-far`, VS Code `Ctrl+Shift+H`) |
| **IDE UI & Navigation** | `\` or `<leader>e` / `<C-\>` / `<leader>tt` | File Explorer (`neo-tree`) / Bottom Terminal / Floating Terminal |
| | `<S-h>` / `<S-l>` / `<leader>bk` / `<leader>;` | Prev/Next Tab / Close Tab / Breadcrumbs Picker (`dropbar`) |
| | `za` / `zR` / `zM` / `zK` | Toggle Fold / Open All / Close All / Peek Fold (`nvim-ufo`) |
| | `<leader>qs` / `<leader>ql` | Restore Workspace Session / Restore Last Session |
| **LSP / C++ / CUDA** | `gd` / `gr` / `K` / `gra` / `grn` | Definition / References / Hover / Code Action / Rename |
| | `<leader>ch` or `<A-o>` | **Switch Header/Source** (`.h`/`.hpp`/`.cuh` ↔ `.cpp`/`.cc`/`.cu`) |
| | `<leader>cA` / `<leader>ct` / `<leader>ci` | Clang AST / Type Hierarchy / Symbol Info |
| | `<leader>f` / `<leader>tf` / `<leader>th` | Format Buffer / Toggle Format-on-Save / Toggle Inlay Hints |
| **Build (Make / CMake)** | `<F7>` / `<leader>bm` / `<leader>bM` | **Smart Build** / Run `make` / Pick Makefile or `.vscode/tasks.json` Task |
| | `<leader>ba` / `<leader>bw` / `<leader>bo` | Re-run Last Build / Watch & Auto-Rebuild / Toggle Output Panel |
| | `<leader>bg` / `<leader>bb` / `<leader>br` / `<leader>bd` | CMake Generate / Build / Run / Debug |
| **Debugging** | `<F5>` / `<F10>` / `<F11>` / `<F12>` | Continue / Step Over / Step Into / Step Out |
| | `<F9>` / `<leader>dB` / `<leader>dl` | Breakpoint / Conditional Breakpoint / Logpoint |
| | `<leader>du` / `<leader>dv` / `<leader>de` / `<leader>dx` | Toggle DAP UI / Toggle Virtual Text / Evaluate / Terminate |
| **CUDA-GDB GPU** | `<leader>dK` / `<leader>dT` / `<leader>dW` / `<leader>dL` | `info cuda` Kernels / Threads / Warps / Lanes |
| | `<leader>dF` / `<leader>dM` / `<leader>dG` | Switch GPU Focus / `compute-sanitizer memcheck` / Interactive `cuda-gdb` |
| **Git / Source Control** | `<leader>gd` / `<leader>gh` / `<leader>gH` | Multi-file Diffview / File History / Repo Commit History |
| | `]c` / `[c` / `<leader>hs` / `<leader>hp` | Next/Prev Hunk / Stage Hunk / Preview Hunk |
| **Static & CUDA Analysis** | `<leader>xx` / `<leader>xX` / `<leader>xQ` | Workspace Diagnostics / Buffer Diagnostics / Quickfix (Trouble) |
| | `<leader>at` / `<leader>ac` / `<leader>as` / `<leader>ai` | `clang-tidy` / `cppcheck` Project / Clang Static Analyzer / `iwyu` |
| | `<leader>ap` / `<leader>aP` / `<leader>aS` | `ptxas -v` Regs & Spills / **PTX** Viewer / **SASS** Viewer |
| | `<leader>am` / `<leader>ar` / `<leader>au` / `<leader>ay` | `compute-sanitizer`: `memcheck` / `racecheck` / `initcheck` / `synccheck` |
| | `<leader>ab` | Generate `compile_commands.json` via `bear` |

> **CUDA Debugging Tip:** Build with `-G` for device-side stepping in `cuda-gdb`, and with `-O3 -lineinfo` for accurate register/spill analysis (`<leader>ap`), SASS inspection (`<leader>aS`), and `compute-sanitizer`.
