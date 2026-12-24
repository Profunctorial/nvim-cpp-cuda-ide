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
│   └── lua/custom/
│       ├── snippets/cpp_cuda.lua      # C++20 / CUDA AI inference LuaSnip snippets (kernel, cudatimer, gtest, torchop)
│       └── plugins/
│           ├── ide.lua                # neo-tree, bufferline, lualine, dropbar, trouble, overseer, grug-far, diffview, neogit, git-conflict, flash, neogen, nvim-ufo, ibl, persistence, toggleterm
│           ├── lsp.lua                # clangd (C++/CUDA), clangd_extensions, Call Hierarchy, smart Header/Source switch, blink.cmp, conform, cmake-tools
│           ├── debug.lua              # nvim-dap + dap-ui + virtual-text + persistent-breakpoints + dap-disasm + .vscode/launch.json + cuda-gdb / codelldb / gdb
│           ├── test.lua               # neotest + neotest-gtest (run & debug GoogleTest cases under cursor)
│           └── analysis.lua           # cppcheck, clang-tidy, Clang Static Analyzer, IWYU, ptxas/PTX/SASS, host C++ ASM, perf/valgrind/nsys/ncu, compute-sanitizer
└── config/
    ├── .clang-tidy                    # Inference-tuned C++/CUDA clang-tidy defaults
    ├── .clang-format                  # LLVM-based C++20/CUDA format style
    └── clangd/config.yaml.template    # Strips NVCC-only flags from compile_commands.json for clean CUDA LSP
```

### Core IDE Capabilities
- **VS Code-like Workbench & Navigation**:
  - **File Explorer** (`neo-tree.nvim`), **Open Editor Tabs** with LSP diagnostic badges (`bufferline.nvim`), **Interactive Breadcrumbs Winbar** (`dropbar.nvim`), **Rich Status Bar** with live build/DAP/LSP/Git status (`lualine.nvim`), **Smart Code Folding** with line-count badges & peek (`nvim-ufo`), **Indent & Active Scope Guides** (`indent-blankline.nvim`), **Flash** 2-keystroke jump (`flash.nvim`), **Treesitter Textobjects** (`af`/`if`, `ac`/`ic`, `aa`/`ia`, `]f`/`[f`), **Doxygen Generator** (`neogen`), **Workspace Session Restore** (`persistence.nvim`), and **Auto OSC 52 Clipboard over SSH** for remote GPU clusters.
  - **Fuzzy Finder (`telescope.nvim` + `fzf-native`)** for files, live grep, open buffers, document/workspace symbols, diagnostics, TODOs, and Git status/commits — plus **Project-Wide Search & Replace** (`grug-far.nvim`), **Interactive Git UI** (`neogit`), **Multi-File Git Diff & File History** (`diffview.nvim`), and **Inline Merge Conflict Resolution** (`git-conflict.nvim`).
- **Integrated Unit Testing (`neotest` + `neotest-gtest`)**:
  - Run or **debug** individual GoogleTest (`TEST` / `TEST_F` / `TEST_P`) cases directly under your cursor via `codelldb` (`<leader>nr`, `<leader>nd`, `<leader>ns`), plus CMake CTest (`<leader>bT`).
- **Integrated Build & Tasks (`overseer.nvim` + `cmake-tools.nvim`)**:
  - Run `make`, pick any `Makefile` target, execute `.vscode/tasks.json` tasks, or build with CMake **directly inside Neovim** (`<F7>` Smart Build, `<leader>bm` Make, `<leader>bM` target picker, `<leader>bw` watch & auto-rebuild on save).
  - Automatic GCC, Clang, and **NVCC** compiler error parsing into Quickfix (`<leader>xQ`) and inline Diagnostics, with live build status in the status bar.
- **C++ & CUDA LSP (`clangd` + `clangd_extensions`)**: Full `.cu` / `.cuh` support with NVCC flag stripping, live `clang-tidy`, inlay hints, **Incoming/Outgoing Call Hierarchy** (`<leader>cI`/`<leader>cO`), IWYU header insertion, smart `.h/.hpp/.cuh` ↔ `.cpp/.cc/.cu` switching (`<leader>ch` / `<A-o>`, with `src/`↔`include/` fallback when `compile_commands.json` is absent), AST, type hierarchy, and custom C++/CUDA LuaSnip snippets.
- **Full GPU + Host Debugging (`nvim-dap` + `dap-ui` + `nvim-dap-virtual-text` + `persistent-breakpoints` + `nvim-dap-disasm`)**:
  - Dedicated **`cuda-gdb` DAP adapter** (`nvim/scripts/cuda_gdb_dap.py`) — host + `__global__` device breakpoints, **persistent breakpoints** across restarts, **`.vscode/launch.json`** auto-loading, configurable env vars (`<leader>dE` for `CUDA_LAUNCH_BLOCKING=1`), **instruction disassembly view** (`<leader>dD` for x86-64 & GPU SASS), inline variable values via **`nvim-dap-virtual-text`**, optional break-on-kernel-launch, attach to Python/PyTorch/vLLM PIDs, plus live GPU inspection commands (`info cuda kernels/threads/warps/lanes`, block/thread focus switching).
  - `codelldb` (fast native LLDB for C++), native GNU `gdb` 17+ DAP, and system `lldb-dap`.
- **Static, Disassembly & Profiling Suite for AI Inference Engineers**:
  - Continuous **`clang-tidy`** (via `clangd`) + live **`cppcheck`** (`nvim-lint`, CUDA-aware so `<<<grid, block>>>` causes zero false positives).
  - On-demand **Clang Static Analyzer** (`clang++ --analyze`) and **Include-What-You-Use (`iwyu`)**.
  - **NVCC `ptxas -v` Resource & Register-Spill Inspector** (`registers/thread`, shared memory, constant memory, `lmem` spills).
  - **Godbolt-style PTX, SASS, and Host C++ Intel Assembly Viewers** (`nvcc --ptx`, `nvdisasm -gi -c`, `clang++ -S -O3 -march=native -masm=intel`).
  - **NVIDIA `compute-sanitizer` Suite** (`memcheck`, `racecheck`, `initcheck`, `synccheck`) + **Host/GPU Profilers** (`perf`, `valgrind`, `nsys`, `ncu`).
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
| | `<leader>cI` / `<leader>cO` / `<leader>cD` | Incoming / Outgoing Call Hierarchy / Generate Doxygen (`neogen`) |
| | `<leader>cA` / `<leader>ct` / `<leader>ci` | Clang AST / Type Hierarchy / Symbol Info |
| | `s` / `S` / `]f` / `[f` / `af` / `aa` | Flash Jump / Treesitter Select / Function & Param Motions/Textobjects |
| | `<leader>f` / `<leader>tf` / `<leader>th` | Format Buffer / Toggle Format-on-Save / Toggle Inlay Hints |
| **Build & Unit Tests** | `<F7>` / `<leader>bm` / `<leader>bM` | **Smart Build** / Run `make` / Pick Makefile or `.vscode/tasks.json` Task |
| | `<leader>ba` / `<leader>bw` / `<leader>bo` | Re-run Last Build / Watch & Auto-Rebuild / Toggle Output Panel |
| | `<leader>bg` / `<leader>bb` / `<leader>br` / `<leader>bT` | CMake Generate / Build / Run / CTest |
| | `<leader>nr` / `<leader>nf` / `<leader>nd` / `<leader>ns` | **Neotest**: Run Test / Run File / Debug Test (`codelldb`) / Summary |
| **Debugging** | `<F5>` / `<F10>` / `<F11>` / `<F12>` | Continue / Step Over / Step Into / Step Out |
| | `<F9>` / `<leader>dB` / `<leader>dl` / `<leader>dC` | Persistent Breakpoint / Conditional / Logpoint / Clear All |
| | `<leader>du` / `<leader>dv` / `<leader>dD` / `<leader>dE` | DAP UI / Virtual Text / **Disassembly View** / **Env Vars** (`CUDA_LAUNCH_BLOCKING`) |
| | `<leader>dJ` / `<leader>de` / `<leader>dx` | Load `.vscode/launch.json` / Evaluate Expression / Terminate |
| **CUDA-GDB GPU** | `<leader>dK` / `<leader>dT` / `<leader>dW` / `<leader>dL` | `info cuda` Kernels / Threads / Warps / Lanes |
| | `<leader>dF` / `<leader>dM` / `<leader>dG` | Switch GPU Focus / `compute-sanitizer memcheck` / Interactive `cuda-gdb` |
| **Git / Source Control** | `<leader>gg` / `<leader>gd` / `<leader>gh` / `<leader>gH` | **Neogit** / Multi-file Diffview / File History / Repo Commit History |
| | `co` / `ct` / `cb` / `]x` / `[x` | Inline Merge Conflict Resolution (`git-conflict.nvim`) |
| | `]c` / `[c` / `<leader>hs` / `<leader>hp` | Next/Prev Hunk / Stage Hunk / Preview Hunk |
| **Static, ASM & Profiling** | `<leader>xx` / `<leader>xX` / `<leader>xQ` | Workspace Diagnostics / Buffer Diagnostics / Quickfix (Trouble) |
| | `<leader>at` / `<leader>ac` / `<leader>as` / `<leader>ai` | `clang-tidy` / `cppcheck` Project / Clang Static Analyzer / `iwyu` |
| | `<leader>ap` / `<leader>aP` / `<leader>aS` / `<leader>aA` | `ptxas -v` / **PTX** / **SASS** / **Host C++ Intel ASM** (`-O3 -march=native`) |
| | `<leader>aF` / `<leader>aV` / `<leader>aN` / `<leader>aC` | `perf stat` / `valgrind` / `nsys` / `ncu` Profilers |
| | `<leader>am` / `<leader>ar` / `<leader>au` / `<leader>ay` | `compute-sanitizer`: `memcheck` / `racecheck` / `initcheck` / `synccheck` |
| | `<leader>ab` | Generate `compile_commands.json` via `bear` |

> **CUDA Debugging Tip:** Build with `-G` for device-side stepping in `cuda-gdb`, and with `-O3 -lineinfo` for accurate register/spill analysis (`<leader>ap`), SASS inspection (`<leader>aS`), and `compute-sanitizer`.
