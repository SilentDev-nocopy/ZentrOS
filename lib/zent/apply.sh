#!/usr/bin/env bash

cmd_apply() {
  local dry="false"
  local bootstrap="false"
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --dry-run) dry="true"; shift ;;
      --bootstrap) bootstrap="true"; shift ;;
      -h|--help)
        cat <<'EOF'
Usage: zent apply [--dry-run] [--bootstrap]

Applies ZentrOS config by linking native app configs to ~/.config/zentos.
  --dry-run    Show actions without changing anything
  --bootstrap  Copy default config to ~/.config/zentos if missing
EOF
        return 0
        ;;
      *) die "Unknown option: $1" ;;
    esac
  done

  if [[ "$bootstrap" == "true" ]]; then
    if [[ "$dry" == "true" && ! -d "$ZENT_USER_CONFIG" ]]; then
      echo "bootstrap: would copy $ZENT_DEFAULT_CONFIG -> $ZENT_USER_CONFIG"
      ZENT_USER_CONFIG="$ZENT_DEFAULT_CONFIG"
    else
      copy_default_config_if_missing
    fi
  fi
  ensure_user_config_exists

  log "Applying ZentrOS config (dry-run=$dry)"

  # Ensure current wallpaper exists (theme bootstrap)
  local theme
  theme="$(zent_conf_get theme "$(zent_default_theme)")"
  ensure_current_theme_assets "$theme" "$dry"

  # Hyprland: link the whole wayland dir as ~/.config/hypr
  zent_link "$ZENT_USER_CONFIG/wayland" "$HOME/.config/hypr" "$dry"

  # Waybar
  zent_link "$ZENT_USER_CONFIG/waybar/config.jsonc" "$HOME/.config/waybar/config.jsonc" "$dry"
  zent_link "$ZENT_USER_CONFIG/waybar/style.css" "$HOME/.config/waybar/style.css" "$dry"

  # foot
  zent_link "$ZENT_USER_CONFIG/foot/foot.ini" "$HOME/.config/foot/foot.ini" "$dry"

  # fuzzel
  zent_link "$ZENT_USER_CONFIG/fuzzel/fuzzel.ini" "$HOME/.config/fuzzel/fuzzel.ini" "$dry"

  # hyprlock/hypridle/hyprpaper live under ~/.config/hypr in our layout,
  # but we also provide direct file links for tools expecting these names.
  zent_link "$ZENT_USER_CONFIG/hyprlock/hyprlock.conf" "$HOME/.config/hypr/hyprlock.conf" "$dry"
  zent_link "$ZENT_USER_CONFIG/hypridle/hypridle.conf" "$HOME/.config/hypr/hypridle.conf" "$dry"
  zent_link "$ZENT_USER_CONFIG/hyprpaper/hyprpaper.conf" "$HOME/.config/hypr/hyprpaper.conf" "$dry"

  # Ensure screenshot dir exists
  local shot_dir
  shot_dir="$(zent_expand_path "$(zent_conf_get screenshot_dir "$HOME/Pictures/Screenshots")")"
  if [[ "$dry" == "true" ]]; then
    echo "mkdir -p $shot_dir"
  else
    ensure_dir "$shot_dir"
  fi

  ok "Apply complete"
  if [[ "$dry" == "false" ]]; then
    log "Tip: run 'zent reload' if Hyprland/Waybar are running."
  fi
}

ensure_current_theme_assets() {
  local theme="$1" dry="$2"
  local theme_dir="$ZENT_USER_CONFIG/themes/$theme"
  local current_dir="$ZENT_USER_CONFIG/current"
  local wallpaper=""

  if [[ -f "$theme_dir/theme.conf" ]]; then
    wallpaper="$(zent_conf_read "$theme_dir/theme.conf" wallpaper "")"
  fi
  if [[ -z "$wallpaper" ]]; then
    # fallback: first image in theme dir
    wallpaper="$(ls "$theme_dir" 2>/dev/null | grep -E '\.(png|jpg|jpeg|webp)$' | head -n 1 || true)"
  fi
  [[ -n "$wallpaper" ]] || { warn "No wallpaper found for theme '$theme'"; return 0; }

  if [[ "$dry" == "true" ]]; then
    echo "mkdir -p $current_dir"
    echo "link $current_dir/wallpaper -> $theme_dir/$wallpaper"
  else
    ensure_dir "$current_dir"
    ln -sfn -- "$theme_dir/$wallpaper" "$current_dir/wallpaper"
  fi

  # Keep a simple state file
  if [[ "$dry" == "true" ]]; then
    echo "write $current_dir/theme -> $theme"
  else
    printf '%s\n' "$theme" > "$current_dir/theme"
  fi
}
