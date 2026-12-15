#!/usr/bin/env bash

cmd_packages() {
  local sub="${1:-list}"
  shift || true
  case "$sub" in
    list)
      echo "Pacman groups (packages/pacman.toml):"
      awk -F'"' '/^\s*"[^"]+",?\s*$/ {print "  - "$2} /^\[groups\./ {gsub(/\[groups\.|\]/,""); print "["$0"]"}' "$ZENT_ROOT/packages/pacman.toml" 2>/dev/null || true
      echo
      echo "AUR groups (packages/aur.toml):"
      awk -F'"' '/^\s*"[^"]+",?\s*$/ {print "  - "$2} /^\[groups\./ {gsub(/\[groups\.|\]/,""); print "["$0"]"}' "$ZENT_ROOT/packages/aur.toml" 2>/dev/null || true
      ;;
    install)
      zent_packages_install "$@"
      ;;
    add|remove)
      warn "packages add/remove is not implemented yet (edit packages/*.toml manually for now)."
      ;;
    *)
      die "Usage: zent packages <list|install|add|remove>"
      ;;
  esac
}

zent_toml_packages() {
  # Very small TOML extractor: prints package names (quoted strings) in order.
  local file="$1"
  awk -F'"' '/^\s*"[^"]+",?\s*$/ {print $2}' "$file"
}

zent_packages_install() {
  local mode="${1:---all}"
  local pacman_file="$ZENT_ROOT/packages/pacman.toml"
  local aur_file="$ZENT_ROOT/packages/aur.toml"
  [[ -f "$pacman_file" ]] || die "Missing: $pacman_file"

  mapfile -t pkgs < <(zent_toml_packages "$pacman_file")
  if [[ ${#pkgs[@]} -gt 0 ]]; then
    log "Installing pacman packages (${#pkgs[@]})..."
    run_as_root pacman -S --needed --noconfirm "${pkgs[@]}"
  fi

  if [[ -f "$aur_file" ]]; then
    mapfile -t aur_pkgs < <(zent_toml_packages "$aur_file")
    if [[ ${#aur_pkgs[@]} -gt 0 ]]; then
      if have paru; then
        log "Installing AUR packages (${#aur_pkgs[@]})..."
        paru -S --needed --noconfirm "${aur_pkgs[@]}"
      else
        warn "paru not found; skipping AUR packages: ${aur_pkgs[*]}"
        warn "Install paru, then run: zent packages install"
      fi
    fi
  fi
  ok "Package install step finished"
}
