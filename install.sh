#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKIP_APT=false
SKIP_SYNC=false
SKIP_FONT=false
USE_COPY=false
CUDA_ARCH_OVERRIDE=""
CUDA_PATH_OVERRIDE=""

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Reproduce the C++ / CUDA Neovim IDE (LSP, DAP/cuda-gdb, static analysis & CUDA kernel tools).

Options:
  --skip-apt            Skip apt package installation (e.g. non-Debian or already installed)
  --skip-sync           Skip headless Lazy plugin & Mason tool sync
  --skip-font           Skip installing JetBrainsMono Nerd Font
  --copy                Copy config files instead of symlinking them to this repo
  --cuda-arch <sm_XX>   Override auto-detected GPU arch (e.g. sm_89, sm_90, sm_61)
  --cuda-path <path>    Override auto-detected CUDA toolkit path (e.g. /usr/local/cuda)
  -h, --help            Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --skip-apt) SKIP_APT=true; shift ;;
    --skip-sync) SKIP_SYNC=true; shift ;;
    --skip-font) SKIP_FONT=true; shift ;;
    --copy) USE_COPY=true; shift ;;
    --cuda-arch) CUDA_ARCH_OVERRIDE="$2"; shift 2 ;;
    --cuda-path) CUDA_PATH_OVERRIDE="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*"; }

# 1. Install system packages (Debian / Ubuntu / Linux Mint)
if [[ "$SKIP_APT" == false ]]; then
  if command -v apt-get >/dev/null 2>&1; then
    log "Installing Neovim, LLVM/Clangd, static analysis & build tools via apt..."
    SUDO=""
    if [[ "$(id -u)" -ne 0 ]]; then
      SUDO="sudo"
    fi
    $SUDO apt-get update -qq
    $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y \
      neovim \
      alacritty \
      clangd \
      clang-tidy \
      clang-format \
      cppcheck \
      iwyu \
      lldb \
      gdb \
      bear \
      ripgrep \
      fd-find \
      tree-sitter-cli \
      cmake \
      ninja-build \
      cmake-format \
      ccache \
      mold \
      git \
      curl \
      unzip \
      python3-venv
  else
    warn "apt-get not found; skipping system package install. Install neovim, clangd, clang-tidy, clang-format, cppcheck, iwyu, lldb, bear, ripgrep, fd, and tree-sitter manually."
  fi
fi

# Ensure `fd` exists on Debian/Ubuntu where the binary is named `fdfind`
mkdir -p "$HOME/.local/bin"
if ! command -v fd >/dev/null 2>&1 && command -v fdfind >/dev/null 2>&1; then
  ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
  log "Linked ~/.local/bin/fd -> $(command -v fdfind)"
fi

# 2. Backup & link (or copy) config files
install_target() {
  local src="$1"
  local dst="$2"
  mkdir -p "$(dirname "$dst")"

  if [[ -L "$dst" ]]; then
    local current
    current="$(readlink -f "$dst" || true)"
    if [[ "$current" == "$src" ]]; then
      log "Already linked: $dst -> $src"
      return
    fi
    rm -f "$dst"
  elif [[ -e "$dst" ]]; then
    local backup="${dst}.bak.$(date +%Y%m%d%H%M%S)"
    warn "Backing up existing $dst -> $backup"
    mv "$dst" "$backup"
  fi

  if [[ "$USE_COPY" == true ]]; then
    cp -a "$src" "$dst"
    log "Copied $src -> $dst"
  else
    ln -s "$src" "$dst"
    log "Linked $dst -> $src"
  fi
}

install_target "$REPO_DIR/nvim" "$HOME/.config/nvim"
install_target "$REPO_DIR/config/.clang-tidy" "$HOME/.clang-tidy"
install_target "$REPO_DIR/config/.clang-format" "$HOME/.clang-format"
install_target "$REPO_DIR/config/alacritty/alacritty.toml" "$HOME/.config/alacritty/alacritty.toml"
chmod +x "$REPO_DIR/scripts/new-cpp-cuda-project"
install_target "$REPO_DIR/scripts/new-cpp-cuda-project" "$HOME/.local/bin/new-cpp-cuda-project"

# 3. Auto-detect CUDA path & GPU compute capability for ~/.config/clangd/config.yaml
detect_cuda_path() {
  if [[ -n "$CUDA_PATH_OVERRIDE" ]]; then
    echo "$CUDA_PATH_OVERRIDE"
    return
  fi
  for candidate in "${CUDA_HOME:-}" "${CUDA_PATH:-}" /usr/local/cuda /usr/lib/cuda; do
    if [[ -n "$candidate" && -d "$candidate" ]]; then
      echo "$candidate"
      return
    fi
  done
  echo "/usr/local/cuda"
}

detect_cuda_arch() {
  if [[ -n "$CUDA_ARCH_OVERRIDE" ]]; then
    echo "$CUDA_ARCH_OVERRIDE"
    return
  fi
  if command -v nvidia-smi >/dev/null 2>&1; then
    local cap
    cap="$(nvidia-smi --query-gpu=compute_cap --format=csv,noheader 2>/dev/null | head -n 1 | tr -d '[:space:]')"
    if [[ "$cap" =~ ^[0-9]+\.[0-9]+$ ]]; then
      echo "sm_${cap/./}"
      return
    fi
  fi
  echo "sm_80"
}

CUDA_PATH_DETECTED="$(detect_cuda_path)"
CUDA_ARCH_DETECTED="$(detect_cuda_arch)"
if [[ -d "$CUDA_PATH_DETECTED/include" && -f "$CUDA_PATH_DETECTED/include/cuda_runtime.h" ]]; then
  CUDA_INCLUDE_DETECTED="$CUDA_PATH_DETECTED/include"
else
  CUDA_INCLUDE_DETECTED="/usr/include"
fi

mkdir -p "$HOME/.config/clangd"
sed \
  -e "s|{{CUDA_PATH}}|$CUDA_PATH_DETECTED|g" \
  -e "s|{{CUDA_ARCH}}|$CUDA_ARCH_DETECTED|g" \
  -e "s|{{CUDA_INCLUDE}}|$CUDA_INCLUDE_DETECTED|g" \
  "$REPO_DIR/config/clangd/config.yaml.template" > "$HOME/.config/clangd/config.yaml"

log "Rendered ~/.config/clangd/config.yaml (CUDA_PATH=$CUDA_PATH_DETECTED, CUDA_ARCH=$CUDA_ARCH_DETECTED, CUDA_INCLUDE=$CUDA_INCLUDE_DETECTED)"

# 4. Install JetBrainsMono Nerd Font for terminal icons (if not already installed)
if [[ "$SKIP_FONT" == false ]]; then
  FONT_DIR="$HOME/.local/share/fonts/JetBrainsMonoNerdFont"
  if [[ ! -d "$FONT_DIR" ]] || [[ -z "$(ls -A "$FONT_DIR" 2>/dev/null)" ]]; then
    log "Installing JetBrainsMono Nerd Font to $FONT_DIR..."
    mkdir -p "$FONT_DIR"
    TMP_ZIP="$(mktemp --suffix=.zip)"
    if curl -fsSL -L "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip" -o "$TMP_ZIP"; then
      unzip -oq "$TMP_ZIP" "*.ttf" -d "$FONT_DIR"
      rm -f "$TMP_ZIP"
      command -v fc-cache >/dev/null 2>&1 && fc-cache -f "$HOME/.local/share/fonts" || true
      # Configure Linux Mint Velocitty terminal automatically if present
      if command -v gsettings >/dev/null 2>&1 && gsettings list-schemas 2>/dev/null | grep -qx 'org.x.velocitty'; then
        gsettings set org.x.velocitty use-system-font false || true
        gsettings set org.x.velocitty font 'JetBrainsMono Nerd Font 11' || true
      fi
    else
      rm -f "$TMP_ZIP"
      warn "Could not download JetBrainsMono Nerd Font; install manually or set vim.g.have_nerd_font = false."
    fi
  else
    log "JetBrainsMono Nerd Font already installed."
  fi
fi

# 5. Sync Neovim plugins, Treesitter grammars, and Mason debug adapters / LSPs
if [[ "$SKIP_SYNC" == false ]]; then
  if command -v nvim >/dev/null 2>&1; then
    log "Syncing Lazy plugins and Treesitter parsers..."
    nvim --headless "+Lazy! sync" +qa
    log "Installing Mason tools (codelldb, cpptools/OpenDebugAD7, neocmakelsp, lua-language-server, stylua)..."
    nvim --headless "+MasonToolsInstallSync" +qa
  else
    warn "nvim not found in PATH; skipping plugin/Mason sync."
  fi
fi

log "Done! Launch 'nvim' to start coding."
