#!/bin/bash
# Local AI module: llama.cpp inside the fence, plus the offline Few library.
# Sourced by install.sh.
# shellcheck source=lib/common.sh

LIBRARY_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/few-library"
MODELS_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/few-models"
SYNC_LIBRARY=${SYNC_LIBRARY:-0}

module_local_ai_install() {
  head_ "Local AI"
  local arch
  arch=$(cpu_arch)
  info "Architecture: $arch"

  if have llama-cli || have llama-server || have llama; then
    ok "llama.cpp is already installed"
  else
    info "llama.cpp is not installed yet"
    pkg_install llama-cpp
  fi

  local f
  for f in few-ai few-sync-docs; do
    if (( DRY_RUN )); then
      plan "install $FEW_ROOT/bin/$f to $FEW_BIN_DIR/$f"
    else
      mkdir -p "$FEW_BIN_DIR"
      install -m 755 "$FEW_ROOT/bin/$f" "$FEW_BIN_DIR/$f"
      record file "$FEW_BIN_DIR/$f"
      ok "Installed $FEW_BIN_DIR/$f"
    fi
  done

  if (( DRY_RUN )); then
    plan "mkdir -p $MODELS_DIR"
    plan "mkdir -p $LIBRARY_DIR"
  else
    mkdir -p "$MODELS_DIR" "$LIBRARY_DIR"
    ok "Model folder: $MODELS_DIR (put one .gguf model file here)"
  fi

  if (( SYNC_LIBRARY )); then
    if (( DRY_RUN )); then
      plan "$FEW_ROOT/bin/few-sync-docs   (downloads the 3 core few.guide guides into $LIBRARY_DIR)"
    else
      "$FEW_ROOT/bin/few-sync-docs" || warn "The Few library was not fully downloaded. Run few-sync-docs again later."
    fi
  else
    info "Offline Few library: run few-sync-docs to download the 3 core few.guide guides, or add --sync-library."
  fi

  info "few-ai always starts the model inside few-sandbox, so it cannot read your key and wallet folders."
  info "few-ai does not download models. Choose a model yourself and check where it comes from."
}
