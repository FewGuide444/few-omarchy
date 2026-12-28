#!/bin/bash
# Privacy module: encrypted DNS, a short telemetry review, optional Mullvad Browser.
# Sourced by install.sh.
# shellcheck source=lib/common.sh

# Omarchy resolves names with systemd-resolved (nsswitch lists "resolve").
# omarchy-dns writes /etc/systemd/resolved.conf and a NetworkManager file.
# Drop-ins in /etc/systemd/resolved.conf.d/ are read after resolved.conf,
# so our drop-in keeps encrypted DNS on even if the DNS provider is changed later.
DNS_DROPIN="/etc/systemd/resolved.conf.d/90-few-encrypted-dns.conf"
DNS_PROVIDER=${DNS_PROVIDER:-quad9}

dns_servers_for() {
  case "$1" in
    quad9)
      # Quad9: 9.9.9.9, DNS over TLS name dns.quad9.net
      echo "9.9.9.9#dns.quad9.net 149.112.112.112#dns.quad9.net 2620:fe::fe#dns.quad9.net 2620:fe::9#dns.quad9.net"
      ;;
    mullvad)
      # Mullvad: 194.242.2.2, DNS over TLS name dns.mullvad.net (only answers over DoT/DoH)
      echo "194.242.2.2#dns.mullvad.net 2a07:e340::2#dns.mullvad.net"
      ;;
    *) return 1 ;;
  esac
}

setup_dns() {
  local servers backup
  servers=$(dns_servers_for "$DNS_PROVIDER") || die "Unknown DNS provider: $DNS_PROVIDER (use quad9 or mullvad)"
  backup="$FEW_STATE_DIR/backup/90-few-encrypted-dns.conf.before"

  info "Encrypted DNS (DNS over TLS) with $DNS_PROVIDER"
  if ! have resolvectl && (( ! DRY_RUN )); then
    warn "systemd-resolved (resolvectl) not found. Skipping encrypted DNS."
    return 0
  fi

  if (( DRY_RUN )); then
    if [[ -e $DNS_DROPIN ]]; then
      plan "back up existing $DNS_DROPIN to $backup"
    fi
    plan "sudo install -d -m 755 /etc/systemd/resolved.conf.d"
    plan "write $DNS_DROPIN with:"
    printf '           [Resolve]\n           DNS=%s\n           FallbackDNS=\n           Domains=~.\n           DNSOverTLS=yes\n' "$servers"
    plan "sudo systemctl reload systemd-resolved"
    plan "check with: resolvectl query few.guide"
    return 0
  fi

  mkdir -p "$FEW_STATE_DIR/backup"
  chmod 700 "$FEW_STATE_DIR" "$FEW_STATE_DIR/backup"
  if [[ -e $DNS_DROPIN && ! -e $backup && ! -e $FEW_STATE_DIR/backup/dns-dropin-was-absent ]]; then
    sudo cp -p "$DNS_DROPIN" "$backup"
    ok "Backed up the existing drop-in to $backup"
  elif [[ ! -e $DNS_DROPIN ]]; then
    : > "$FEW_STATE_DIR/backup/dns-dropin-was-absent"
  fi

  sudo install -d -m 755 /etc/systemd/resolved.conf.d
  sudo tee "$DNS_DROPIN" >/dev/null <<EOF
# Added by Few for Omarchy. Remove with: ./install.sh --uninstall
[Resolve]
DNS=$servers
FallbackDNS=
Domains=~.
DNSOverTLS=yes
EOF
  record dns-dropin "$DNS_DROPIN"
  sudo systemctl reload systemd-resolved 2>/dev/null || sudo systemctl restart systemd-resolved

  if resolvectl query few.guide >/dev/null 2>&1; then
    ok "Encrypted DNS is set and name lookups work"
  else
    warn "Encrypted DNS is set, but a test lookup failed. Some networks block DNS over TLS on port 853."
    warn "To undo: ./install.sh --uninstall"
  fi
}

review_telemetry() {
  info "Telemetry review (read only, nothing is changed)"
  if [[ -f /etc/os-release ]] && grep -qi omarchy /etc/os-release 2>/dev/null; then
    ok "Omarchy detected"
  fi
  if have systemctl; then
    if systemctl is-enabled systemd-coredump.socket >/dev/null 2>&1; then
      info "systemd-coredump is on. Crash dumps can hold data from memory. Not changed."
    fi
  fi
  info "AI agents can upload session feedback. Omarchy's manual says DSH_TELEMETRY_MODE=DISABLED for one of them."
  info "Browsers and agents have their own settings. Check them in each app."
}

# Mullvad Browser, optional: ./install.sh --module privacy --with-mullvad-browser
MULLVAD_VERSION="16.0.4"
MULLVAD_FPR="EF6E286DDA85EA2A4BA7DE684E2C6E8793298290"
MULLVAD_BASE="https://dist.torproject.org/mullvadbrowser"
WITH_MULLVAD=${WITH_MULLVAD:-0}

install_mullvad_browser() {
  local arch tmp name
  arch=$(cpu_arch)
  if [[ $arch != x86_64 ]]; then
    warn "The Mullvad Browser Linux build used here is x86_64 only (this computer is $arch). Skipping."
    return 0
  fi
  name="mullvad-browser-linux-x86_64-$MULLVAD_VERSION.tar.xz"

  if [[ -x $FEW_OPT_DIR/mullvad-browser/Browser/mullvadbrowser.real ]]; then
    ok "Mullvad Browser is already installed"
    return 0
  fi

  if (( DRY_RUN )); then
    plan "download $MULLVAD_BASE/$MULLVAD_VERSION/$name and .asc"
    plan "check the signature with the pinned key keys/tor-browser-developers.asc ($MULLVAD_FPR)"
    plan "unpack to $FEW_OPT_DIR/mullvad-browser and add a launcher in $FEW_APPS_DIR"
    return 0
  fi

  tmp=$(make_tmp)
  info "Downloading Mullvad Browser $MULLVAD_VERSION"
  fetch "$MULLVAD_BASE/$MULLVAD_VERSION/$name" "$tmp/$name"
  fetch "$MULLVAD_BASE/$MULLVAD_VERSION/$name.asc" "$tmp/$name.asc"
  verify_sig "$FEW_ROOT/keys/tor-browser-developers.asc" "$MULLVAD_FPR" "$tmp/$name.asc" "$tmp/$name" \
    || die "Mullvad Browser was not installed because the signature did not check out."

  mkdir -p "$FEW_OPT_DIR" "$FEW_APPS_DIR"
  rm -rf -- "$FEW_OPT_DIR/mullvad-browser"
  tar -xJf "$tmp/$name" -C "$FEW_OPT_DIR"
  # Mullvad Browser's own registration writes the launcher with correct paths.
  if ( cd "$FEW_OPT_DIR/mullvad-browser" && ./start-mullvad-browser.desktop --register-app >/dev/null 2>&1 ); then
    record file "$FEW_APPS_DIR/start-mullvad-browser.desktop"
  else
    warn "Could not add Mullvad Browser to the app launcher. Start it with $FEW_OPT_DIR/mullvad-browser/start-mullvad-browser"
  fi
  record dir "$FEW_OPT_DIR/mullvad-browser"
  ok "Mullvad Browser $MULLVAD_VERSION installed for your user in $FEW_OPT_DIR/mullvad-browser"
}

module_privacy() {
  head_ "Privacy"
  setup_dns
  review_telemetry
  if (( WITH_MULLVAD )); then
    install_mullvad_browser
  else
    info "Mullvad Browser is optional. Add --with-mullvad-browser to install it."
  fi
}
