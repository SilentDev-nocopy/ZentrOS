#!/usr/bin/env bash

cmd_theme() {
  local sub="${1:-list}"
  shift || true
  case "$sub" in
    list)
      ensure_user_config_exists
      local current
      current="$(zent_conf_get theme "$(zent_default_theme)")"
      echo "Themes:"
      for d in "$ZENT_USER_CONFIG/themes"/*; do
        [[ -d "$d" ]] || continue
        local name
        name="$(basename "$d")"
        if [[ "$name" == "$current" ]]; then
          echo "  * $name"
        else
          echo "    $name"
        fi
      done
      ;;
    current)
      ensure_user_config_exists
      zent_conf_get theme "$(zent_default_theme)"
      echo
      ;;
    set)
      local name="${1:-}"
      [[ -n "$name" ]] || die "Usage: zent theme set <name>"
      ensure_user_config_exists
      [[ -d "$ZENT_USER_CONFIG/themes/$name" ]] || die "Theme not found: $name"
      zent_conf_set theme "$name"
      ensure_current_theme_assets "$name" "false"
      ok "Theme set: $name"
      log "Run 'zent apply' or 'zent reload' to refresh components."
      ;;
    *)
      die "Usage: zent theme <list|current|set>"
      ;;
  esac
}

# Minimal in-place key=value setter for zentos.conf
zent_conf_set() {
  local key="$1" value="$2"
  local file
  file="$(zent_conf_file)"
  ensure_dir "$(dirname "$file")"
  touch "$file"
  if grep -qE "^[[:space:]]*${key}=" "$file"; then
    sed -i "s|^[[:space:]]*${key}=.*|${key}=${value}|" "$file"
  else
    printf '%s=%s\n' "$key" "$value" >> "$file"
  fi
}
