# nvim-cpp-cuda-ide

A modular, reproducible **Neovim 0.11+ IDE configuration for C++ & CUDA AI Inference Engineering**, inspired by TJ DeVries' [`kickstart.nvim`](https://github.com/nvim-lua/kickstart.nvim).

Built for writing, debugging, and optimizing high-performance C++20 and CUDA kernels (PyTorch/vLLM/TensorRT custom ops, CUTLASS, standalone CUDA engines).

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
│   ├── init.lua                       # Kickstart core: options, CUDA ft, Telescope, Treesitter, Which-Key, Mini
│   ├── lazy-lock.json                 # Pinned plugin revisions
│   └── lua/custom/plugins/
│       ├── ide.lua                    # neo-tree, trouble.nvim, treesitter-context, toggleterm, overseer
│       ├── lsp.lua                    # clangd (C++/CUDA), clangd_extensions, blink.cmp, conform, cmake-tools
│       ├── debug.lua                  # nvim-dap + dap-ui + virtual-text (cuda-gdb, codelldb, gdb DAP, lldb-dap)
│       └── analysis.lua               # cppcheck, clang-tidy, Clang Static Analyzer, IWYU, ptxas/PTX/SASS, compute-sanitizer
└── config/
    ├── .clang-tidy                    # Inference-tuned C++/CUDA clang-tidy defaults
    ├── .clang-format                  # LLVM-based C++20/CUDA format style
    └── clangd/config.yaml.template    # Strips NVCC-only flags from compile_commands.json for clean CUDA LSP
```

### Core Capabilities
- **C++ & CUDA LSP (`clangd` + `clangd_extensions`)**: Full `.cu` / `.cuh` support with NVCC flag stripping, live `clang-tidy`, inlay hints, IWYU header insertion, `.h/.cuh` ↔ `.cpp/.cu` switching, AST, and type hierarchy.
- **Full GPU + Host Debugging (`nvim-dap` + `dap-ui` + `dap-virtual-text`)**:
  - `cuda-gdb` via `cpptools` (`OpenDebugAD7`) — host + `__global__` device breakpoints, optional break-on-kernel-launch, attach to Python/PyTorch/vLLM PIDs, plus live GPU inspection commands (`info cuda kernels/threads/warps/lanes`, block/thread focus switching).
  - `codelldb` (fast native LLDB for C++), native GNU `gdb` 17+ DAP, and system `lldb-dap`.
- **Static & Dynamic Analysis for AI Inference Engineers**:
  - Continuous **`clang-tidy`** (via `clangd`) + live **`cppcheck`** (`nvim-lint`, CUDA-aware so `<<<grid, block>>>` causes zero false positives).
  - On-demand **Clang Static Analyzer** (`clang++ --analyze`) and **Include-What-You-Use (`iwyu`)**.
  - **NVCC `ptxas -v` Resource & Register-Spill Inspector** (`registers/thread`, shared memory, constant memory, `lmem` spills).
  - **PTX & Inline-Source SASS Disassembly Viewers** (`nvcc --ptx`, `nvdisasm -gi -c`).
  - **NVIDIA `compute-sanitizer` Suite** (`memcheck`, `racecheck`, `initcheck`, `synccheck`).
  - **CMake IDE Integration** (`cmake-tools.nvim`) & **`bear`** for non-CMake `compile_commands.json` generation.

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

## Keybinding Reference (`<leader>` = `Space`)

> See **[KEYBINDINGS.md](./KEYBINDINGS.md)** for the full reference including all completion, navigation, Git, toggle, and custom command bindings.

| Category | Keymap | Action |
|---|---|---|
| **Navigation & UI** | `<leader>sf` / `<leader>sg` / `<leader><leader>` | Find Files / Live Grep / Open Buffers |
| | `\` or `<leader>e` / `<C-\>` | File Explorer (`neo-tree`) / Integrated Terminal |
| **LSP / C++ / CUDA** | `gd` / `gr` / `K` / `gra` / `grn` | Definition / References / Hover / Code Action / Rename |
| | `<leader>ch` | Switch Header/Source (`.h`/`.cuh` ↔ `.cpp`/`.cu`) |
| | `<leader>cA` / `<leader>ct` / `<leader>ci` | Clang AST / Type Hierarchy / Symbol Info |
| | `<leader>f` / `<leader>tf` / `<leader>th` | Format Buffer / Toggle Format-on-Save / Toggle Inlay Hints |
| **Debugging** | `<F5>` / `<F10>` / `<F11>` / `<F12>` | Continue / Step Over / Step Into / Step Out |
| | `<F9>` / `<leader>dB` / `<leader>dl` | Breakpoint / Conditional Breakpoint / Logpoint |
| | `<leader>du` / `<leader>de` / `<leader>dx` | Toggle DAP UI / Evaluate Expression / Terminate |
| **CUDA-GDB GPU** | `<leader>dK` / `<leader>dT` / `<leader>dW` / `<leader>dL` | `info cuda` Kernels / Threads / Warps / Lanes |
| | `<leader>dF` / `<leader>dM` / `<leader>dG` | Switch GPU Focus / Toggle Memcheck / Interactive `cuda-gdb` Terminal |
| **Static Analysis** | `<leader>xx` / `<leader>xX` | Workspace / Buffer Diagnostics (Trouble) |
| | `<leader>at` / `<leader>ac` / `<leader>as` / `<leader>ai` | `clang-tidy` / `cppcheck` Project / Clang Static Analyzer / `iwyu` |
| **CUDA Perf & Sanitize** | `<leader>ap` | NVCC `ptxas -v` register count, shared mem & **lmem spill** report |
| | `<leader>aP` / `<leader>aS` | View **PTX** / inline-source **SASS** (`nvdisasm -gi -c`) |
| | `<leader>am` / `<leader>ar` / `<leader>au` / `<leader>ay` | `compute-sanitizer`: `memcheck` / `racecheck` / `initcheck` / `synccheck` |
| **Build / CMake** | `<leader>bg` / `<leader>bb` / `<leader>br` / `<leader>bd` | CMake Generate / Build / Run / Debug |
| | `<leader>ab` | Generate `compile_commands.json` via `bear` |

> **CUDA Debugging Tip:** Build with `-G` for device-side stepping in `cuda-gdb`, and with `-O3 -lineinfo` for accurate register/spill analysis (`<leader>ap`), SASS inspection (`<leader>aS`), and `compute-sanitizer`.
