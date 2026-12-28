#!/bin/bash
# Bitcoin module: Sparrow Wallet and Feather Desktop (Nostr).
# Sourced by install.sh. Every download is checked before anything is installed.
# shellcheck source=lib/common.sh

# Sparrow Wallet, from the official GitHub release.
# Verification: the manifest is signed by Craig Raw's key, and the tarball's
# SHA-256 must match the signed manifest. Same steps as sparrowwallet.com/download.
SPARROW_VERSION="2.5.7"
SPARROW_FPR="D4D0D3202FC06849A257B38DE94618334C674B40"
SPARROW_BASE="https://github.com/sparrowwallet/sparrow/releases/download"

# Feather Desktop, a keyboard-first Nostr reader built for Omarchy.
# Sign-in uses a NIP-46 remote signer, so the Nostr private key stays in the signer.
# Verification: SHA-256 from the SHA256SUMS file on the same GitHub release.
# The project does not publish a signature, so this checks the download is intact
# and matches what the release lists. It does not prove who built it.
FEATHER_VERSION="0.171.5"
FEATHER_BASE="https://github.com/dergigi/feather-desktop/releases/download"

install_sparrow() {
  local arch tmp name
  arch=$(cpu_arch)
  case "$arch" in
    x86_64|aarch64) ;;
    *) warn "Sparrow has no Linux build for $arch. Skipping Sparrow."; return 0 ;;
  esac
  name="sparrowwallet-$SPARROW_VERSION-$arch.tar.gz"
  info "Architecture: $arch. Sparrow file: $name"

  if [[ -x $FEW_OPT_DIR/sparrow/bin/Sparrow ]] && grep -qx "$SPARROW_VERSION" "$FEW_OPT_DIR/sparrow/.few-version" 2>/dev/null; then
    ok "Sparrow $SPARROW_VERSION is already installed"
    return 0
  fi

  if (( DRY_RUN )); then
    plan "download $SPARROW_BASE/$SPARROW_VERSION/$name"
    plan "download $SPARROW_BASE/$SPARROW_VERSION/sparrow-$SPARROW_VERSION-manifest.txt and .asc"
    plan "check the manifest signature with the pinned key keys/craig-raw.asc ($SPARROW_FPR)"
    plan "check the SHA-256 of $name against the signed manifest"
    plan "unpack to $FEW_OPT_DIR/sparrow, add $FEW_BIN_DIR/sparrow and a launcher in $FEW_APPS_DIR"
    return 0
  fi

  tmp=$(make_tmp)
  info "Downloading Sparrow $SPARROW_VERSION"
  fetch "$SPARROW_BASE/$SPARROW_VERSION/$name" "$tmp/$name"
  fetch "$SPARROW_BASE/$SPARROW_VERSION/sparrow-$SPARROW_VERSION-manifest.txt" "$tmp/manifest.txt"
  fetch "$SPARROW_BASE/$SPARROW_VERSION/sparrow-$SPARROW_VERSION-manifest.txt.asc" "$tmp/manifest.txt.asc"

  verify_sig "$FEW_ROOT/keys/craig-raw.asc" "$SPARROW_FPR" "$tmp/manifest.txt.asc" "$tmp/manifest.txt" \
    || die "Sparrow was not installed because the signature did not check out."
  check_sha256_in_manifest "$tmp/manifest.txt" "$tmp/$name" "$name" \
    || die "Sparrow was not installed because the download did not match the signed manifest."

  mkdir -p "$FEW_OPT_DIR" "$FEW_BIN_DIR" "$FEW_APPS_DIR"
  rm -rf -- "$FEW_OPT_DIR/sparrow.new"
  mkdir -p "$FEW_OPT_DIR/sparrow.new"
  tar -xzf "$tmp/$name" -C "$FEW_OPT_DIR/sparrow.new" --strip-components=1
  rm -rf -- "$FEW_OPT_DIR/sparrow"
  mv "$FEW_OPT_DIR/sparrow.new" "$FEW_OPT_DIR/sparrow"
  printf '%s\n' "$SPARROW_VERSION" > "$FEW_OPT_DIR/sparrow/.few-version"

  cat > "$FEW_BIN_DIR/sparrow" <<EOF
#!/bin/sh
exec "\$HOME/.local/opt/sparrow/bin/Sparrow" "\$@"
EOF
  chmod 755 "$FEW_BIN_DIR/sparrow"

  cat > "$FEW_APPS_DIR/sparrow.desktop" <<EOF
[Desktop Entry]
Name=Sparrow
Comment=Sparrow Bitcoin wallet
Exec=$FEW_OPT_DIR/sparrow/bin/Sparrow %U
Icon=$FEW_OPT_DIR/sparrow/lib/Sparrow.png
Terminal=false
Type=Application
Categories=Finance;Network;
MimeType=application/psbt;application/bitcoin-transaction;x-scheme-handler/bitcoin;
StartupWMClass=Sparrow
EOF
  have update-desktop-database && update-desktop-database "$FEW_APPS_DIR" >/dev/null 2>&1

  record dir "$FEW_OPT_DIR/sparrow"
  record file "$FEW_BIN_DIR/sparrow"
  record file "$FEW_APPS_DIR/sparrow.desktop"
  ok "Sparrow $SPARROW_VERSION installed for your user in $FEW_OPT_DIR/sparrow"
}

install_feather() {
  local arch tmp name
  arch=$(cpu_arch)
  if [[ $arch != x86_64 ]]; then
    warn "Feather Desktop has no Linux build for $arch (only x86_64 as of $FEATHER_VERSION). Skipping Feather. Sparrow is still installed."
    return 0
  fi
  name="feather-desktop-$FEATHER_VERSION-1-x86_64.pkg.tar.zst"

  if have pacman && [[ $(pacman -Q feather-desktop 2>/dev/null | awk '{print $2}') == "$FEATHER_VERSION-1" ]]; then
    ok "Feather Desktop $FEATHER_VERSION is already installed"
    return 0
  fi

  if (( DRY_RUN )); then
    plan "download $FEATHER_BASE/v$FEATHER_VERSION/$name and SHA256SUMS"
    plan "check the SHA-256 of $name against SHA256SUMS"
    plan "sudo pacman -U <the checked package>"
    return 0
  fi

  have pacman || die "pacman not found. Feather Desktop installs on Omarchy or Arch Linux."
  tmp=$(make_tmp)
  info "Downloading Feather Desktop $FEATHER_VERSION"
  fetch "$FEATHER_BASE/v$FEATHER_VERSION/$name" "$tmp/$name"
  fetch "$FEATHER_BASE/v$FEATHER_VERSION/SHA256SUMS" "$tmp/SHA256SUMS"
  check_sha256_in_manifest "$tmp/SHA256SUMS" "$tmp/$name" "$name" \
    || die "Feather Desktop was not installed because the download did not match SHA256SUMS."

  sudo pacman -U --noconfirm "$tmp/$name"
  record aur-package feather-desktop
  ok "Feather Desktop $FEATHER_VERSION installed"
}

module_bitcoin() {
  head_ "Bitcoin and Nostr"
  install_sparrow
  install_feather
}
