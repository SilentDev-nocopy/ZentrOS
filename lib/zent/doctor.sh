#!/usr/bin/env bash

cmd_doctor() {
  local fix="false"
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --fix) fix="true"; shift ;;
      *) die "Usage: zent doctor [--fix]" ;;
    esac
  done

  log "ZentrOS doctor (fix=$fix)"
  local problems=0

  # Config
  if [[ -d "$ZENT_USER_CONFIG" ]]; then
    ok "User config exists: $ZENT_USER_CONFIG"
  else
    warn "User config missing: $ZENT_USER_CONFIG"
    problems=$((problems+1))
    if [[ "$fix" == "true" ]]; then
      copy_default_config_if_missing
    fi
  fi

  # Required commands
  local cmds=(hyprland waybar foot fuzzel hyprlock hypridle hyprpaper grim slurp wl-copy brave nmcli)
  for c in "${cmds[@]}"; do
    if have "$c"; then
      ok "cmd: $c"
    else
      warn "missing cmd: $c"
      problems=$((problems+1))
    fi
  done

  # Config links (basic)
  check_link "$HOME/.config/hypr" "$ZENT_USER_CONFIG/wayland" || problems=$((problems+1))
  check_link "$HOME/.config/waybar/config.jsonc" "$ZENT_USER_CONFIG/waybar/config.jsonc" || problems=$((problems+1))
  check_link "$HOME/.config/foot/foot.ini" "$ZENT_USER_CONFIG/foot/foot.ini" || problems=$((problems+1))

  # Services
  if systemctl is-enabled NetworkManager >/dev/null 2>&1; then ok "service enabled: NetworkManager"; else warn "service not enabled: NetworkManager"; problems=$((problems+1)); fi
  if systemctl is-enabled bluetooth >/dev/null 2>&1; then ok "service enabled: bluetooth"; else warn "service not enabled: bluetooth (ok if no BT)"; fi

  if [[ $problems -eq 0 ]]; then
    ok "Doctor: no issues found"
  else
    warn "Doctor: $problems issue(s) found"
    if [[ "$fix" == "false" ]]; then
      log "Run: zent doctor --fix (limited) or zent apply --bootstrap"
    fi
    return 1
  fi
}

check_link() {
  local dst="$1" expected_src="$2"
  if [[ -L "$dst" ]]; then
    local cur
    cur="$(readlink -f "$dst" || true)"
    local exp
    exp="$(readlink -f "$expected_src" || true)"
    if [[ "$cur" == "$exp" ]]; then
      ok "link: $dst"
      return 0
    fi
    warn "link mismatch: $dst -> $cur (expected $exp)"
    return 1
  elif [[ -e "$dst" ]]; then
    warn "not a symlink (expected link): $dst"
    return 1
  else
    warn "missing: $dst"
    return 1
  fi
}
