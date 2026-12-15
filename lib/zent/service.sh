#!/usr/bin/env bash

cmd_service() {
  local sub="${1:-list}"
  shift || true
  case "$sub" in
    list)
      echo "Managed services (MVP):"
      echo "  system: NetworkManager bluetooth greetd"
      echo "  user:   pipewire pipewire-pulse wireplumber"
      ;;
    enable)
      local name="${1:-}"; [[ -n "$name" ]] || die "Usage: zent service enable <name>"
      zent_service_enable "$name"
      ;;
    disable)
      local name="${1:-}"; [[ -n "$name" ]] || die "Usage: zent service disable <name>"
      zent_service_disable "$name"
      ;;
    *)
      die "Usage: zent service <list|enable|disable>"
      ;;
  esac
}

zent_service_enable() {
  local name="$1"
  case "$name" in
    NetworkManager|bluetooth|greetd)
      run_as_root systemctl enable --now "$name"
      ok "Enabled system service: $name"
      ;;
    pipewire|pipewire-pulse|wireplumber)
      systemctl --user enable --now "$name"
      ok "Enabled user service: $name"
      ;;
    *)
      die "Unknown/unsupported service: $name"
      ;;
  esac
}

zent_service_disable() {
  local name="$1"
  case "$name" in
    NetworkManager|bluetooth|greetd)
      run_as_root systemctl disable --now "$name"
      ok "Disabled system service: $name"
      ;;
    pipewire|pipewire-pulse|wireplumber)
      systemctl --user disable --now "$name"
      ok "Disabled user service: $name"
      ;;
    *)
      die "Unknown/unsupported service: $name"
      ;;
  esac
}
