#!/bin/bash
# Fence module: AI Agent Safety Fence.
# Sourced by install.sh.
# shellcheck source=lib/common.sh

# Folders that hold keys, seeds, wallet files or saved logins (relative to $HOME).
FENCE_DIRS=(
  .sparrow
  .config/Sparrow
  .bitcoin
  .electrum
  .lnd
  .lightning
  .specter
  .walletwasabi
  .electrs
  .ssh
  .gnupg
  .password-store
  .local/share/keyrings
  .local/share/feather-desktop
  .config/feather-desktop
  .local/share/few-fedi-pwa
)

install_fence_tools() {
  info "bubblewrap gives each program its own view of the file system"
  pkg_install bubblewrap

  local f
  for f in few-sandbox few-check; do
    if (( DRY_RUN )); then
      plan "install $FEW_ROOT/bin/$f to $FEW_BIN_DIR/$f"
    else
      mkdir -p "$FEW_BIN_DIR"
      install -m 755 "$FEW_ROOT/bin/$f" "$FEW_BIN_DIR/$f"
      record file "$FEW_BIN_DIR/$f"
      ok "Installed $FEW_BIN_DIR/$f"
    fi
  done
  case ":$PATH:" in
    *":$FEW_BIN_DIR:"*) ;;
    *) warn "$FEW_BIN_DIR is not on your PATH in this shell. Omarchy adds it in new terminals." ;;
  esac
}

lock_sensitive_dirs() {
  info "Lock key and wallet folders so other user accounts on this computer cannot open them"
  local d p mode
  local found=0
  for d in "${FENCE_DIRS[@]}"; do
    p="$HOME/$d"
    [[ -d $p ]] || continue
    found=1
    if [[ -L $p ]]; then
      warn "$p is a symlink. Left as is."
      continue
    fi
    mode=$(stat -c '%a' "$p")
    if [[ $mode == 700 ]]; then
      ok "$p is already 700"
      continue
    fi
    if (( DRY_RUN )); then
      plan "chmod 700 $p   (now $mode)"
    else
      chmod 700 "$p"
      record chmod "$p $mode"
      ok "chmod 700 $p (was $mode)"
    fi
  done
  (( found )) || info "None of these folders exist yet. Nothing to lock."
  info "Folder modes stop other accounts. They do not stop programs running as you, such as AI agents. The fence does that."
}

install_ignore_templates() {
  info "Ignore files for AI coding tools (these are requests to the tool, not a lock)"
  local dest="$FEW_SHARE_DIR/ignore-templates"
  if (( DRY_RUN )); then
    plan "copy ignore templates to $dest"
  else
    mkdir -p "$dest"
    install -m 644 "$FEW_ROOT"/templates/* "$dest/"
    record dir "$dest"
    ok "Copied ignore templates to $dest"
  fi
  info "See $dest/README.txt for how to use them. Your agent settings are not edited."
}

check_fence() {
  if (( DRY_RUN )); then
    plan "run few-sandbox --check"
    return 0
  fi
  if "$FEW_BIN_DIR/few-sandbox" --check; then
    ok "Fence test passed"
  else
    warn "Fence test did not pass. Run few-sandbox --check to see why."
  fi
}

module_fence() {
  head_ "AI Agent Safety Fence"
  install_fence_tools
  lock_sensitive_dirs
  install_ignore_templates
  check_fence
  say ""
  info "Start an AI agent inside the fence with: few-sandbox claude   (or codex, grok, and so on)"
}
