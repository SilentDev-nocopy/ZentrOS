#!/usr/bin/env bash

cmd_update() {
  local yes="false"
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -y|--yes) yes="true"; shift ;;
      -h|--help)
        cat <<'EOF'
Usage: zent update [-y]

MVP update flow:
  - lock + log
  - sudo keepalive
  - pacman -Syu (+ paru -Syu if present)
  - pull ZentrOS repo
  - zent apply
EOF
        return 0
        ;;
      *) die "Unknown option: $1" ;;
    esac
  done

  local lockfile="/tmp/zentos-update.lock"
  exec 9>"$lockfile"
  if ! flock -n 9; then
    die "Another zent update appears to be running."
  fi

  local logfile="/tmp/zentos-update.log"
  log "Logging to $logfile"
  {
    echo "=== zent update $(date -Is) ==="
  } >>"$logfile"

  if [[ "$yes" != "true" ]]; then
    printf "Proceed with ZentrOS update? [y/N] "
    read -r ans
    [[ "$ans" == "y" || "$ans" == "Y" ]] || die "Aborted."
  fi

  require_cmd sudo
  sudo -v
  # keepalive
  ( while true; do sudo -n true; sleep 60; kill -0 "$$" 2>/dev/null || exit; done ) &
  local sudo_keepalive_pid=$!
  trap 'kill "$sudo_keepalive_pid" 2>/dev/null || true' EXIT

  log "Updating system packages..."
  sudo pacman -Syu --noconfirm | tee -a "$logfile"

  if have paru; then
    log "Updating AUR packages (paru)..."
    paru -Syu --noconfirm | tee -a "$logfile"
  else
    warn "paru not found; skipping AUR update"
  fi

  if git -C "$ZENT_ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    log "Pulling ZentrOS repo..."
    git -C "$ZENT_ROOT" pull --ff-only | tee -a "$logfile" || warn "Repo pull failed (continuing)"
  fi

  log "Applying config..."
  "$ZENT_ROOT/bin/zent" apply | tee -a "$logfile"

  ok "Update complete."
  log "If kernel/critical packages changed, reboot is recommended."
}
