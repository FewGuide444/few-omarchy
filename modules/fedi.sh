#!/bin/bash
# Fedi module: a desktop launcher for the Fedi web app (https://app.fedi.xyz).
# Sourced by install.sh.
#
# The launcher opens Fedi in Chromium, Chrome or Brave as an app window, with
# its own browser profile in ~/.local/share/few-fedi-pwa. That profile is kept
# apart from your normal browser, from Sparrow and from your key folders, and
# the AI Agent Safety Fence hides it from AI agents.
# shellcheck source=lib/common.sh

FEDI_URL="https://app.fedi.xyz"
FEDI_PROFILE="${XDG_DATA_HOME:-$HOME/.local/share}/few-fedi-pwa"
FEDI_ICON_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/512x512/apps"
FEDI_ICON_URL="https://app.fedi.xyz/assets/icons/icon-512.png"

module_fedi() {
  head_ "Fedi"
  local launcher="$FEW_BIN_DIR/few-fedi"
  local desktop="$FEW_APPS_DIR/few-fedi.desktop"
  local icon="$FEDI_ICON_DIR/few-fedi.png"

  if (( DRY_RUN )); then
    plan "install $launcher (opens $FEDI_URL as an app window with its own profile in $FEDI_PROFILE)"
    plan "write $desktop"
    plan "download the Fedi icon from $FEDI_ICON_URL to $icon"
    plan "create $FEDI_PROFILE with mode 700"
  else
    mkdir -p "$FEW_BIN_DIR" "$FEW_APPS_DIR" "$FEDI_ICON_DIR" "$FEDI_PROFILE"
    chmod 700 "$FEDI_PROFILE"

    cat > "$launcher" <<'EOF'
#!/bin/sh
# Opens the Fedi web app in its own window and its own browser profile.
# Part of Few for Omarchy.
profile="${XDG_DATA_HOME:-$HOME/.local/share}/few-fedi-pwa"
mkdir -p "$profile"
chmod 700 "$profile"
for browser in chromium chromium-browser google-chrome-stable google-chrome brave brave-browser; do
  if command -v "$browser" >/dev/null 2>&1; then
    exec "$browser" --user-data-dir="$profile" --class=few-fedi --ozone-platform-hint=auto \
      --app=https://app.fedi.xyz "$@"
  fi
done
echo "few-fedi: no Chromium, Chrome or Brave found. Open https://app.fedi.xyz in your browser." >&2
exit 1
EOF
    chmod 755 "$launcher"

    cat > "$desktop" <<EOF
[Desktop Entry]
Version=1.0
Name=Fedi
Comment=Fedi web app, in its own browser profile
Exec=$launcher
Icon=few-fedi
Terminal=false
Type=Application
Categories=Network;
StartupNotify=true
StartupWMClass=few-fedi
EOF

    if fetch "$FEDI_ICON_URL" "$icon" 2>/dev/null && [[ -s $icon ]]; then
      record file "$icon"
      ok "Fedi icon saved"
    else
      rm -f -- "$icon"
      warn "Could not download the Fedi icon. The launcher still works, with a generic icon."
    fi
    have update-desktop-database && update-desktop-database "$FEW_APPS_DIR" >/dev/null 2>&1

    record file "$launcher"
    record file "$desktop"
    ok "Fedi launcher added to the app launcher"
    ok "Fedi profile folder: $FEDI_PROFILE (mode 700)"
  fi

  info "The desktop web app is for daily wallet and chat use."
  info "Creating a Manifold federation and offline ecash stay in the Fedi mobile app."
  info "The Fedi profile is kept apart from Sparrow and your key folders. Uninstall leaves it in place."
}
