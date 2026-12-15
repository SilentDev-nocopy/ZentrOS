#!/usr/bin/env bash

cmd_install() {
  local do_packages="true"
  local do_services="true"
  local do_apply="true"
  local do_greetd="ask"
  local do_links="true"
  local user_name="${SUDO_USER:-$USER}"

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --no-packages) do_packages="false"; shift ;;
      --no-services) do_services="false"; shift ;;
      --no-apply) do_apply="false"; shift ;;
      --no-links) do_links="false"; shift ;;
      --greetd) do_greetd="yes"; shift ;;
      --no-greetd) do_greetd="no"; shift ;;
      --user) user_name="${2:-}"; shift 2 ;;
      -h|--help)
        cat <<'EOF'
Usage: zent install [options]

Fresh Arch setup (MVP):
  - installs packages from packages/*.toml (pacman + AUR via paru if present)
  - deploys default config to ~/.config/zentos if missing
  - applies config (symlinks)
  - installs zent/zentos-menu command links
  - optionally configures greetd autologin + Hyprland
  - enables core services

Options:
  --no-packages   Skip package installation
  --no-services   Skip service enablement
  --no-apply      Skip config apply
  --no-links      Skip /usr/local/bin command links
  --greetd        Configure greetd autologin without prompting
  --no-greetd     Skip greetd configuration
  --user <name>   Autologin user for greetd (default: current user)
EOF
        return 0
        ;;
      *) die "Unknown option: $1" ;;
    esac
  done

  log "ZentrOS install starting (MVP)"
  log "Root: $ZENT_ROOT"
  log "User: $user_name"

  if [[ "$do_packages" == "true" ]]; then
    zent_packages_install
  else
    warn "Skipping package install"
  fi

  # Deploy config to the target user's home when running under sudo.
  local target_home="$HOME"
  if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
    target_home="$(getent passwd "$SUDO_USER" | cut -d: -f6)"
    [[ -n "$target_home" ]] || target_home="$HOME"
  fi
  # If we were invoked with sudo but want to deploy to the real user config,
  # handle the common case by using that user's XDG config path.
  local target_config="$target_home/.config/zentos"
  if [[ ! -d "$target_config" ]]; then
    ensure_dir "$(dirname "$target_config")"
    cp -a "$ZENT_DEFAULT_CONFIG" "$target_config"
    if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
      chown -R "$SUDO_USER":"$SUDO_USER" "$target_config" || true
    fi
    ok "Deployed default config to $target_config"
  else
    log "User config already exists: $target_config"
  fi

  if [[ "$do_links" == "true" ]]; then
    install_command_links
  fi

  if [[ "$do_apply" == "true" ]]; then
    # Apply as the target user context by pointing ZENT_USER_CONFIG at target config.
    local old_user_config="$ZENT_USER_CONFIG"
    ZENT_USER_CONFIG="$target_config"
    cmd_apply
    ZENT_USER_CONFIG="$old_user_config"
  else
    warn "Skipping apply"
  fi

  if [[ "$do_greetd" == "ask" ]]; then
    if [[ -t 0 ]]; then
      printf "Configure greetd autologin for user '%s'? [y/N] " "$user_name"
      read -r ans || true
      if [[ "$ans" == "y" || "$ans" == "Y" ]]; then
        do_greetd="yes"
      else
        do_greetd="no"
      fi
    else
      do_greetd="no"
    fi
  fi

  if [[ "$do_greetd" == "yes" ]]; then
    configure_greetd "$user_name"
  else
    warn "Skipping greetd configuration (template: $ZENT_ROOT/system/greetd/config.toml)"
  fi

  if [[ "$do_services" == "true" ]]; then
    log "Enabling services..."
    run_as_root systemctl enable --now NetworkManager || warn "Failed to enable NetworkManager"
    run_as_root systemctl enable --now bluetooth || warn "Failed to enable bluetooth"
    if [[ -f /etc/greetd/config.toml ]]; then
      run_as_root systemctl enable greetd || warn "Failed to enable greetd"
    else
      warn "greetd config not installed at /etc/greetd/config.toml"
    fi

    # User services (best-effort; may fail in chroot/live without user session)
    if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
      log "User services (pipewire) should be enabled in the user session:"
      log "  systemctl --user enable --now pipewire pipewire-pulse wireplumber"
    else
      systemctl --user enable --now pipewire pipewire-pulse wireplumber 2>/dev/null || \
        warn "Could not enable user pipewire services now (enable in user session)."
    fi
  else
    warn "Skipping services"
  fi

  ok "Install finished (MVP)."
  log "Next: review $target_config, then reboot/login to Hyprland via greetd when configured."
}

install_command_links() {
  local bin_dir="/usr/local/bin"
  log "Installing command links to $bin_dir"
  run_as_root mkdir -p "$bin_dir"
  run_as_root ln -sfn "$ZENT_ROOT/bin/zent" "$bin_dir/zent"
  run_as_root ln -sfn "$ZENT_ROOT/bin/zentos-menu" "$bin_dir/zentos-menu"
  ok "Linked: $bin_dir/zent -> $ZENT_ROOT/bin/zent"
  ok "Linked: $bin_dir/zentos-menu -> $ZENT_ROOT/bin/zentos-menu"
}

configure_greetd() {
  local user_name="$1"
  [[ -n "$user_name" ]] || die "greetd user name is empty"

  local template="$ZENT_ROOT/system/greetd/config.toml"
  [[ -f "$template" ]] || die "Missing greetd template: $template"

  log "Configuring greetd autologin for user: $user_name"
  run_as_root mkdir -p /etc/greetd

  if [[ -f /etc/greetd/config.toml ]]; then
    local bak="/etc/greetd/config.toml.zentos.bak.$(date +%Y%m%d%H%M%S)"
    run_as_root cp -a /etc/greetd/config.toml "$bak"
    warn "Backed up existing /etc/greetd/config.toml -> $bak"
  fi

  # Write a concrete config (not just a template copy) for MVP autologin.
  local tmp
  tmp="$(mktemp)"
  cat > "$tmp" <<EOF
# ZentrOS greetd config (generated)
[terminal]
vt = 1

[initial_session]
command = "Hyprland"
user = "${user_name}"

[default_session]
command = "agreety --cmd Hyprland"
user = "greeter"
EOF
  run_as_root install -m 0644 "$tmp" /etc/greetd/config.toml
  rm -f "$tmp"
  ok "Installed /etc/greetd/config.toml"
}
