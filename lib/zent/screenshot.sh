#!/usr/bin/env bash

cmd_screenshot() {
  local mode="${1:-region}"
  ensure_user_config_exists

  require_cmd grim
  require_cmd wl-copy

  local dir copy
  dir="$(zent_expand_path "$(zent_conf_get screenshot_dir "$HOME/Pictures/Screenshots")")"
  copy="$(zent_conf_get screenshot_copy_to_clipboard true)"
  ensure_dir "$dir"

  local ts file
  ts="$(date +%Y-%m-%d_%H-%M-%S)"
  file="$dir/screenshot-$ts.png"

  case "$mode" in
    region|area|select)
      require_cmd slurp
      local geom
      geom="$(slurp)" || exit 1
      grim -g "$geom" "$file"
      ;;
    full|screen)
      grim "$file"
      ;;
    *)
      die "Usage: zent screenshot <region|full>"
      ;;
  esac

  if [[ "$copy" == "true" ]]; then
    wl-copy < "$file"
  fi

  ok "Screenshot saved: $file"
  if [[ "$copy" == "true" ]]; then
    log "Copied to clipboard."
  fi
}

cmd_wallpaper() {
  local sub="${1:-}"
  shift || true
  case "$sub" in
    set)
      local file="${1:-}"
      [[ -n "$file" ]] || die "Usage: zent wallpaper set <file>"
      [[ -f "$file" ]] || die "File not found: $file"
      ensure_user_config_exists
      local current_dir="$ZENT_USER_CONFIG/current"
      ensure_dir "$current_dir"
      ln -sfn -- "$(readlink -f "$file")" "$current_dir/wallpaper"
      ok "Wallpaper set: $file"
      # refresh hyprpaper if running
      if have hyprctl && pgrep -x hyprpaper >/dev/null 2>&1; then
        hyprctl hyprpaper preload "$(readlink -f "$current_dir/wallpaper")" >/dev/null 2>&1 || true
        hyprctl hyprpaper wallpaper ",$(readlink -f "$current_dir/wallpaper")" >/dev/null 2>&1 || true
      fi
      ;;
    pick)
      # MVP placeholder: open file manager in wallpapers folder; can be replaced by menu/provider later.
      ensure_user_config_exists
      local dir="$ZENT_USER_CONFIG/themes"
      if have nautilus; then
        nautilus "$dir" >/dev/null 2>&1 &
      else
        log "Wallpaper dir: $dir"
      fi
      ;;
    *)
      die "Usage: zent wallpaper <set|pick>"
      ;;
  esac
}
