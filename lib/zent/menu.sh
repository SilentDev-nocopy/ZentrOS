#!/usr/bin/env bash

cmd_menu() {
  ensure_user_config_exists
  local cmd
  cmd="$(zent_conf_get menu_command "zentos-menu --config $ZENT_USER_CONFIG/menu.jsonc")"
  [[ -n "$cmd" ]] || die "menu_command is empty in zentos.conf"

  # If the configured command's binary is missing, fall back to fuzzel with a helpful message.
  local bin
  bin="${cmd%% *}"
  if ! have "$bin"; then
    if [[ "$bin" == "zentos-menu" ]]; then
      warn "zentos-menu not found. Set menu_command in ~/.config/zentos/zentos.conf or install zentos-menu."
      if have fuzzel; then
        log "Falling back to: fuzzel"
        exec fuzzel
      fi
      die "No menu launcher available (install zentos-menu or fuzzel)."
    fi
    die "Menu command not found: $bin (check menu_command in zentos.conf)"
  fi

  # Run via bash -lc to allow args in config while keeping it simple.
  bash -lc "$cmd"
}
