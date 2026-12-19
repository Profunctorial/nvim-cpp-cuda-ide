# __PROJECT_NAME__

Starter C++20 & CUDA project configured for Neovim (`clangd`, `clang-tidy`, `clang-format`, `cppcheck`, `cmake-tools.nvim`, `cuda-gdb` / `codelldb` DAP, and NVIDIA `compute-sanitizer`).

## Quick Start

```bash
# Build with full GPU + host debug symbols (-G) for cuda-gdb stepping
make debug

# Build optimized with -lineinfo for profiling, ptxas/SASS inspection, and compute-sanitizer
make relwithdebinfo

# Run binary
make run

# Run NVIDIA compute-sanitizer (memcheck / racecheck)
make sanitize
make racecheck

# Build with host AddressSanitizer + UBSan
make asan
```

## Inside Neovim
- `<leader>bg` / `<leader>bb` / `<leader>br` — CMake Generate / Build / Run (auto-links `compile_commands.json`).
- `<F5>` — Launch `cuda-gdb` (Host + GPU) or `codelldb` on `./build/debug/__PROJECT_NAME__`.
- `<leader>ch` — Switch between `include/kernels.cuh` and `src/kernels.cu`.
- `<leader>ap` / `<leader>aP` / `<leader>aS` — Inspect `ptxas -v` register/spill usage, PTX, and inline-source SASS.
- `<leader>am` / `<leader>ar` / `<leader>au` / `<leader>ay` — Run `compute-sanitizer` (`memcheck` / `racecheck` / `initcheck` / `synccheck`).
- `<leader>xx` / `<leader>at` / `<leader>ac` — Diagnostics (Trouble), `clang-tidy`, and `cppcheck`.
