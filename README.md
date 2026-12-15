# ZentrOS

Opinionated Arch Linux + Hyprland desktop setup (not a distro) — installer + configs + theme + scripts.

## Goals
- Arch Linux + Hyprland based, works on laptops and desktops
- Native config formats where possible
- Central `zent` CLI to install/apply/update/manage the setup
- No Apple/Mac support, no notification daemon

## Repo layout
- `bin/zent` – main CLI entrypoint
- `lib/zent/` – CLI modules
- `config/` – default user config deployed to `~/.config/zentos/`
- `packages/` – package lists (`pacman.toml`, `aur.toml`)
- `system/` – system config templates (e.g. greetd)
- `scripts/` – helper/migration scripts
- `iso/` – archiso profile (later)

## Config model (native-first)
User-editable source of truth: `~/.config/zentos/`

- `zentos.conf` – small meta config (theme, profile, menu command, screenshot settings)
- `apps.conf` – default apps
- `menu.jsonc` – menu definition (Chider-style dotted IDs, ZentrOS actions)
- `wayland/` – native Hyprland `.conf` files (`bind.conf` uses native `bind = ...`)
- `waybar/`, `foot/`, `fuzzel/`, `hyprlock/`, `hypridle/`, `hyprpaper/` – native app configs
- `themes/<name>/` – theme metadata + wallpaper

`zent apply` links/generates the needed app configs from `~/.config/zentos/`.

## CLI (MVP)

```bash
./bin/zent help
./bin/zent apply --bootstrap      # deploy ~/.config/zentos + link native configs
./bin/zent doctor
./bin/zent reload
```

Key commands: `install`, `apply`, `menu`, `edit/config`, `theme`, `keybinds`, `screenshot`, `update`, `packages`, `service`.

## Menu (Quickshell, no build)

`zentos-menu` is a small Quickshell-based menu (QML/JS, no compile step).
- Config: `~/.config/zentos/menu.jsonc` (Chider-style dotted IDs)
- Launcher: `bin/zentos-menu` (wrapper around `quickshell -p config/zentos-menu`)
- `zent menu` runs `menu_command` from `zentos.conf` (default: `zentos-menu --config ...`)

## Status
Step 1: repo skeleton + default native config templates + package lists.
Step 2: `zent` CLI MVP (apply/install/update/doctor/theme/menu/screenshot/packages/service scaffolding).
Step 3: Quickshell-based `zentos-menu` (centered fade overlay, Chider-style Nord look) — no build.
