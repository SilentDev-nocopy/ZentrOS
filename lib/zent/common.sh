#!/usr/bin/env bash

# Common helpers for zent.

if [[ -t 1 ]]; then
  C_GREEN=$'\033[32m'; C_YELLOW=$'\033[33m'; C_RED=$'\033[31m'; C_DIM=$'\033[2m'; C_RESET=$'\033[0m'
else
  C_GREEN=""; C_YELLOW=""; C_RED=""; C_DIM=""; C_RESET=""
fi

log()  { printf '%s\n' "${C_DIM}[zent]${C_RESET} $*"; }
ok()   { printf '%s\n' "${C_GREEN}[ok]${C_RESET} $*"; }
warn() { printf '%s\n' "${C_YELLOW}[warn]${C_RESET} $*" >&2; }
err()  { printf '%s\n' "${C_RED}[err]${C_RESET} $*" >&2; }
die()  { err "$*"; exit 1; }

have() { command -v "$1" >/dev/null 2>&1; }

ensure_dir() { mkdir -p -- "$1"; }

zent_default_theme() { echo "nord"; }

zent_conf_file() { echo "$ZENT_USER_CONFIG/zentos.conf"; }
zent_apps_file() { echo "$ZENT_USER_CONFIG/apps.conf"; }

# Read key=value from a simple conf file. Ignores comments/blank lines.
# Usage: zent_conf_read <file> <key> [default]
zent_conf_read() {
  local file="$1" key="$2" default="${3:-}"
  if [[ ! -f "$file" ]]; then
    printf '%s' "$default"
    return 0
  fi
  local line value
  line="$(grep -E "^[[:space:]]*${key}=" "$file" | tail -n 1 || true)"
  if [[ -z "$line" ]]; then
    printf '%s' "$default"
    return 0
  fi
  value="${line#*=}"
  # trim leading/trailing whitespace
  value="${value#${value%%[![:space:]]*}}"
  value="${value%${value##*[![:space:]]}}"
  printf '%s' "$value"
}

zent_conf_get() {
  zent_conf_read "$(zent_conf_file)" "$1" "${2:-}"
}

zent_app_get() {
  zent_conf_read "$(zent_apps_file)" "$1" "${2:-}"
}

zent_conf_get_editor() {
  local e
  e="$(zent_app_get editor code)"
  printf '%s' "$e"
}

ensure_user_config_exists() {
  if [[ ! -d "$ZENT_USER_CONFIG" ]]; then
    die "User config not found: $ZENT_USER_CONFIG (run: zent install or zent apply --bootstrap)"
  fi
}

copy_default_config_if_missing() {
  if [[ -d "$ZENT_USER_CONFIG" ]]; then
    return 0
  fi
  ensure_dir "$(dirname "$ZENT_USER_CONFIG")"
  cp -a "$ZENT_DEFAULT_CONFIG" "$ZENT_USER_CONFIG"
  ok "Deployed default config to $ZENT_USER_CONFIG"
}

# Expand leading ~ for paths from config
zent_expand_path() {
  local p="$1"
  case "$p" in
    "~") printf '%s' "$HOME" ;;
    "~/"*) printf '%s/%s' "$HOME" "${p:2}" ;;
    *) printf '%s' "$p" ;;
  esac
}

# Safe symlink: backs up existing real file/dir if it would be replaced.
zent_link() {
  local src="$1" dst="$2" dry="${3:-false}"
  local parent
  parent="$(dirname "$dst")"
  if [[ "$dry" == "true" ]]; then
    echo "link $dst -> $src"
    return 0
  fi
  ensure_dir "$parent"

  if [[ -L "$dst" ]]; then
    local cur
    cur="$(readlink -f "$dst" || true)"
    local want
    want="$(readlink -f "$src" || true)"
    if [[ "$cur" == "$want" ]]; then
      return 0
    fi
    rm -f -- "$dst"
  elif [[ -e "$dst" ]]; then
    local bak="$dst.zentos.bak.$(date +%Y%m%d%H%M%S)"
    mv -- "$dst" "$bak"
    warn "Backed up existing $dst -> $bak"
  fi
  ln -s -- "$src" "$dst"
}

zent_copy() {
  local src="$1" dst="$2" dry="${3:-false}"
  if [[ "$dry" == "true" ]]; then
    echo "copy $src -> $dst"
    return 0
  fi
  ensure_dir "$(dirname "$dst")"
  cp -f -- "$src" "$dst"
}

require_cmd() {
  local c="$1"
  have "$c" || die "Missing command: $c"
}

is_root() { [[ "${EUID:-$(id -u)}" -eq 0 ]]; }

run_as_root() {
  if is_root; then
    "$@"
  else
    sudo "$@"
  fi
}
