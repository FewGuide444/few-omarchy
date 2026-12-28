#!/bin/bash
# shellcheck disable=SC2034 # these settings are used by the scripts that source this file
# Shared helpers for Few for Omarchy. Sourced by install.sh and the modules.
# Nothing in this file talks to the network.

FEW_VERSION="1.1.0-staging"

# Where our own files go. ~/.local/bin is already on PATH in Omarchy
# (see default/bash/envs in the Omarchy source).
FEW_BIN_DIR="$HOME/.local/bin"
FEW_OPT_DIR="$HOME/.local/opt"
FEW_SHARE_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/few-for-omarchy"
FEW_STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/few-for-omarchy"
FEW_APPS_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"

if [[ -t 1 && -z ${NO_COLOR:-} ]]; then
  C_RESET=$'\033[0m'; C_BOLD=$'\033[1m'; C_DIM=$'\033[2m'
  C_GREEN=$'\033[32m'; C_YELLOW=$'\033[33m'; C_RED=$'\033[31m'; C_BLUE=$'\033[34m'
else
  C_RESET=""; C_BOLD=""; C_DIM=""; C_GREEN=""; C_YELLOW=""; C_RED=""; C_BLUE=""
fi

DRY_RUN=${DRY_RUN:-0}

say()   { printf '%s\n' "$*"; }
head_() { printf '\n%s%s%s\n' "$C_BOLD" "$*" "$C_RESET"; }
ok()    { printf '  %s✓%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
info()  { printf '  %s·%s %s\n' "$C_BLUE" "$C_RESET" "$*"; }
warn()  { printf '  %s!%s %s\n' "$C_YELLOW" "$C_RESET" "$*"; }
fail()  { printf '  %s✗%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; }
die()   { fail "$*"; exit 1; }
plan()  { printf '  %swould:%s %s\n' "$C_DIM" "$C_RESET" "$*"; }

have() { command -v "$1" >/dev/null 2>&1; }

# Quote a command for display.
show_cmd() {
  local out="" a
  for a in "$@"; do out+="$(printf '%q' "$a") "; done
  printf '%s' "${out% }"
}

# Run a command, or in dry-run mode only print it.
run() {
  if (( DRY_RUN )); then
    plan "$(show_cmd "$@")"
  else
    "$@"
  fi
}

# Record something we installed or changed, so --uninstall can undo it.
record() {
  (( DRY_RUN )) && return 0
  mkdir -p "$FEW_STATE_DIR"
  local kind="$1"; shift
  local line="$kind	$*"
  touch "$FEW_STATE_DIR/manifest.tsv"
  grep -qxF -- "$line" "$FEW_STATE_DIR/manifest.tsv" || printf '%s\n' "$line" >> "$FEW_STATE_DIR/manifest.tsv"
}

# Install Arch packages that are missing, using Omarchy's own helper when present.
pkg_install() {
  local missing=() p
  for p in "$@"; do
    if have pacman && pacman -Q -- "$p" >/dev/null 2>&1; then
      ok "$p is already installed"
    else
      missing+=("$p")
    fi
  done
  (( ${#missing[@]} )) || return 0
  if have omarchy-pkg-add; then
    run omarchy pkg add "${missing[@]}"
  elif have pacman; then
    run sudo pacman -S --needed --noconfirm -- "${missing[@]}"
  elif (( DRY_RUN )); then
    plan "omarchy pkg add ${missing[*]}   (pacman not found here; this is not an Arch system)"
  else
    die "pacman not found. Few for Omarchy installs packages on Omarchy or Arch Linux."
  fi
  local m
  for m in "${missing[@]}"; do record package "$m"; done
}

# Download over HTTPS only.
fetch() {
  local url="$1" dest="$2"
  curl --fail --silent --show-error --location --proto '=https' --tlsv1.2 \
    --retry 2 --output "$dest" "$url"
}

# Make a temporary folder that is removed when the script exits.
FEW_TMP_DIRS=()
make_tmp() {
  local d
  d=$(mktemp -d "${TMPDIR:-/tmp}/few-for-omarchy.XXXXXXXX")
  chmod 700 "$d"
  FEW_TMP_DIRS+=("$d")
  printf '%s' "$d"
}
cleanup_tmp() {
  local d
  for d in "${FEW_TMP_DIRS[@]:-}"; do
    [[ -n $d && -d $d ]] && rm -rf -- "$d"
  done
  return 0
}

# Verify a detached signature with a pinned key kept in keys/.
# The key is imported into a throwaway keyring, not your own.
# verify_sig <keyfile> <expected fingerprint> <signature> <signed file>
verify_sig() {
  local keyfile="$1" want="$2" sig="$3" file="$4"
  local gpghome status primary
  gpghome=$(make_tmp)
  GNUPGHOME="$gpghome" gpg --batch --quiet --import "$keyfile" 2>/dev/null \
    || { fail "Could not load the pinned key $keyfile"; return 1; }
  status=$(GNUPGHOME="$gpghome" gpg --batch --status-fd 1 --verify "$sig" "$file" 2>/dev/null || true)
  if grep -q '^\[GNUPG:\] \(BADSIG\|ERRSIG\|EXPSIG\|EXPKEYSIG\|REVKEYSIG\)' <<<"$status"; then
    fail "Signature check failed for $(basename "$file")"
    return 1
  fi
  primary=$(awk '/^\[GNUPG:\] VALIDSIG /{print $NF}' <<<"$status")
  if [[ -z $primary ]]; then
    fail "No valid signature found for $(basename "$file")"
    return 1
  fi
  if [[ $primary != "$want" ]]; then
    fail "Signed by $primary, expected $want"
    return 1
  fi
  ok "Good signature from $primary on $(basename "$file")"
}

# Check one file against a SHA-256 manifest ("<hash> *<name>" or "<hash>  <name>").
check_sha256_in_manifest() {
  local manifest="$1" file="$2" name="$3" want got
  want=$(awk -v n="$name" '{ f=$2; sub(/^\*/, "", f); if (f == n) print $1 }' "$manifest")
  [[ -n $want ]] || { fail "$name is not listed in $(basename "$manifest")"; return 1; }
  got=$(sha256sum "$file" | awk '{print $1}')
  if [[ $got != "$want" ]]; then
    fail "SHA-256 mismatch for $name"
    return 1
  fi
  ok "SHA-256 matches for $name"
}

# Architecture: x86_64 or aarch64 (arm64 is treated as aarch64).
# FEW_ARCH=aarch64 is only honoured during --dry-run, so a real install always
# uses the architecture of the computer it runs on.
cpu_arch() {
  local arch
  if [[ -n ${FEW_ARCH:-} ]]; then
    if (( DRY_RUN )); then
      arch=$FEW_ARCH
    else
      printf "%s\n" "  ! FEW_ARCH is only used with --dry-run. Using the architecture of this computer." >&2
      arch=$(uname -m)
    fi
  else
    arch=$(uname -m)
  fi
  case "$arch" in
    arm64|aarch64) echo aarch64 ;;
    amd64|x86_64) echo x86_64 ;;
    *) echo "$arch" ;;
  esac
}
