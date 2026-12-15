#!/usr/bin/env bash

cmd_install() {
  local do_packages="true"
  local do_services="true"
  local do_apply="true"
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --no-packages) do_packages="false"; shift ;;
      --no-services) do_services="false"; shift ;;
      --no-apply) do_apply="false"; shift ;;
      -h|--help)
        cat <<'EOF'
Usage: zent install [--no-packages] [--no-services] [--no-apply]

Fresh Arch setup (MVP):
  - installs packages from packages/*.toml (pacman + AUR via paru if present)
  - deploys default config to ~/.config/zentos if missing
  - applies config (symlinks)
  - enables core services (NetworkManager, bluetooth, greetd) when requested
EOF
        return 0
        ;;
      *) die "Unknown option: $1" ;;
    esac
  done

  log "ZentrOS install starting (MVP)"
  log "Root: $ZENT_ROOT"

  if [[ "$do_packages" == "true" ]]; then
    zent_packages_install
  else
    warn "Skipping package install"
  fi

  copy_default_config_if_missing

  if [[ "$do_apply" == "true" ]]; then
    cmd_apply
  else
    warn "Skipping apply"
  fi

  if [[ "$do_services" == "true" ]]; then
    log "Enabling services..."
    run_as_root systemctl enable --now NetworkManager || warn "Failed to enable NetworkManager"
    run_as_root systemctl enable --now bluetooth || warn "Failed to enable bluetooth"
    # greetd is templated; do not force-enable blindly without user config, but offer enable.
    if [[ -f /etc/greetd/config.toml ]]; then
      run_as_root systemctl enable greetd || warn "Failed to enable greetd"
    else
      warn "greetd config not installed at /etc/greetd/config.toml (template: $ZENT_ROOT/system/greetd/config.toml)"
    fi
  else
    warn "Skipping services"
  fi

  ok "Install finished (MVP)."
  log "Next: review ~/.config/zentos, then reboot/login to Hyprland via greetd when configured."
}
