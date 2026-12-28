#!/bin/bash
# Few for Omarchy: installer.
#
#   ./install.sh --dry-run --all          show every change without making it
#   ./install.sh --all                   install all three modules
#   ./install.sh --module fence          install one module (bitcoin, privacy, fence)
#   ./install.sh --uninstall             undo what this installer changed
#
# Nothing is downloaded and run in one step. Downloads are saved to a
# temporary folder, checked, and only then installed.

set -euo pipefail

FEW_ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=lib/common.sh
source "$FEW_ROOT/lib/common.sh"
# shellcheck source=modules/bitcoin.sh
source "$FEW_ROOT/modules/bitcoin.sh"
# shellcheck source=modules/privacy.sh
source "$FEW_ROOT/modules/privacy.sh"
# shellcheck source=modules/fence.sh
source "$FEW_ROOT/modules/fence.sh"
# shellcheck source=modules/fedi.sh
source "$FEW_ROOT/modules/fedi.sh"
# shellcheck source=modules/local-ai.sh
source "$FEW_ROOT/modules/local-ai.sh"

trap cleanup_tmp EXIT

DRY_RUN=0
DO_UNINSTALL=0
PROFILE=""
MODULES=()

usage() {
  cat <<'EOF'
Few for Omarchy

Usage:
  ./install.sh --dry-run --all                 Show what would change. Changes nothing.
  ./install.sh --all                           Install Bitcoin, privacy and the fence.
  ./install.sh --module <name>                 Install one module: bitcoin, privacy, fence,
                                               fedi or local-ai. Repeat --module to pick more.
  ./install.sh --profile pocket                Experimental pocket preset: bitcoin, privacy,
                                               fence, fedi and local-ai for ARM64 tablets.
  ./install.sh --sync-library                  With local-ai, download the 3 core few.guide guides.
  FEW_ARCH=aarch64 ./install.sh --dry-run ...  Pretend another architecture, dry run only.
  ./install.sh --module privacy --dns mullvad  Use Mullvad DNS instead of Quad9.
  ./install.sh --with-mullvad-browser          Also install Mullvad Browser (with privacy).
  ./install.sh --uninstall [--dry-run]         Undo what this installer changed.
  ./install.sh --help

Run it as your normal user, not with sudo. It asks for your password only
when a step needs it, such as installing a package or setting DNS.
EOF
}

add_module() {
  local m
  for m in "${MODULES[@]:-}"; do [[ $m == "$1" ]] && return 0; done
  MODULES+=("$1")
}

while (( $# )); do
  case "$1" in
    --dry-run|-n) DRY_RUN=1 ;;
    --all) add_module bitcoin; add_module privacy; add_module fence ;;
    --module)
      shift
      case "${1:-}" in
        bitcoin|privacy|fence|fedi|local-ai) add_module "$1" ;;
        *) die "Unknown module: ${1:-none}. Use bitcoin, privacy, fence, fedi or local-ai." ;;
      esac
      ;;
    --module=*)
      case "${1#--module=}" in
        bitcoin|privacy|fence|fedi|local-ai) add_module "${1#--module=}" ;;
        *) die "Unknown module: ${1#--module=}. Use bitcoin, privacy, fence, fedi or local-ai." ;;
      esac
      ;;
    --dns)
      shift
      case "${1:-}" in
        quad9|mullvad) DNS_PROVIDER="$1" ;;
        *) die "Unknown DNS provider: ${1:-none}. Use quad9 or mullvad." ;;
      esac
      ;;
    --profile)
      shift
      case "${1:-}" in
        pocket)
          PROFILE=pocket
          add_module bitcoin; add_module privacy; add_module fence
          add_module fedi; add_module local-ai
          ;;
        *) die "Unknown profile: ${1:-none}. Use pocket." ;;
      esac
      ;;
    --sync-library) SYNC_LIBRARY=1 ;;
    --with-mullvad-browser) WITH_MULLVAD=1; add_module privacy ;;
    --uninstall) DO_UNINSTALL=1 ;;
    -h|--help) usage; exit 0 ;;
    --version) echo "few-for-omarchy $FEW_VERSION"; exit 0 ;;
    *) usage; die "Unknown option: $1" ;;
  esac
  shift
done
export DRY_RUN

if (( EUID == 0 )); then
  die "Please run this as your normal user, not as root or with sudo."
fi

undo() {
  local manifest="$FEW_STATE_DIR/manifest.tsv"
  head_ "Undo Few for Omarchy"
  if [[ ! -f $manifest ]]; then
    info "No record of an install found in $FEW_STATE_DIR. Nothing to undo."
    return 0
  fi

  local kind value path mode backup
  # Walk the record from last to first.
  while IFS=$'\t' read -r kind value; do
    case "$kind" in
      file)
        if [[ -e $value ]]; then
          if (( DRY_RUN )); then plan "remove $value"; else rm -f -- "$value"; ok "Removed $value"; fi
        fi
        ;;
      dir)
        if [[ -d $value ]]; then
          if (( DRY_RUN )); then plan "remove $value"; else rm -rf -- "$value"; ok "Removed $value"; fi
        fi
        ;;
      chmod)
        path=${value% *}; mode=${value##* }
        if [[ -d $path ]]; then
          if (( DRY_RUN )); then plan "chmod $mode $path"; else chmod "$mode" "$path"; ok "Restored mode $mode on $path"; fi
        fi
        ;;
      dns-dropin)
        backup="$FEW_STATE_DIR/backup/90-few-encrypted-dns.conf.before"
        if [[ -e $backup ]]; then
          if (( DRY_RUN )); then plan "sudo cp -p $backup $value"; else sudo cp -p "$backup" "$value"; ok "Restored the earlier $value"; fi
        elif [[ -e $value ]]; then
          if (( DRY_RUN )); then plan "sudo rm -f $value"; else sudo rm -f -- "$value"; ok "Removed $value"; fi
        fi
        if (( ! DRY_RUN )); then
          sudo systemctl reload systemd-resolved 2>/dev/null || sudo systemctl restart systemd-resolved 2>/dev/null || true
        fi
        ;;
    esac
  done < <(tac "$manifest")

  head_ "Left in place on purpose"
  local pkgs=()
  while IFS=$'\t' read -r kind value; do
    [[ $kind == package || $kind == aur-package ]] && pkgs+=("$value")
  done < "$manifest"
  if (( ${#pkgs[@]} )); then
    info "Packages this installer added: ${pkgs[*]}"
    info "Remove them yourself if you want, with: omarchy pkg drop <package>"
  fi
  info "Your Sparrow wallets, Nostr data and browser profile are never touched. Sparrow keeps them in ~/.sparrow."

  if (( ! DRY_RUN )); then
    rm -rf -- "$FEW_STATE_DIR"
    ok "Removed the install record"
  fi
}

if (( DO_UNINSTALL )); then
  undo
  exit 0
fi

if (( ${#MODULES[@]} == 0 )); then
  usage
  exit 1
fi

say "${C_BOLD}Few for Omarchy${C_RESET} $FEW_VERSION"
ARCH=$(cpu_arch)
if [[ -n $PROFILE ]]; then
  say "Profile: $PROFILE. Architecture: $ARCH"
else
  say "Architecture: $ARCH"
fi
if [[ $ARCH != x86_64 && $ARCH != aarch64 ]]; then
  warn "This pack supports x86_64 and aarch64. Some downloads may be skipped on $ARCH."
fi
if (( DRY_RUN )); then
  say "${C_YELLOW}Dry run.${C_RESET} Nothing will be changed. Lines marked \"would:\" are the exact steps."
fi
if [[ -f /etc/os-release ]] && ! grep -qiE 'omarchy|arch' /etc/os-release; then
  warn "This does not look like Omarchy or Arch Linux. Package steps will not run here."
fi

for m in bitcoin privacy fence fedi local-ai; do
  for chosen in "${MODULES[@]}"; do
    if [[ $chosen == "$m" ]]; then
      if [[ $m == local-ai ]]; then module_local_ai_install; else "module_$m"; fi
    fi
  done
done

head_ "Done"
if (( DRY_RUN )); then
  say "  Dry run finished. Run the same command without --dry-run to apply it."
else
  say "  Run few-check to see where things stand."
  say "  Undo with: ./install.sh --uninstall"
fi
printf '\n  %sfew.guide%s\n' "$C_DIM" "$C_RESET"
