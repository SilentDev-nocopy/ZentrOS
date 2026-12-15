# ZentrOS ISO profile (MVP)

Target: **UEFI + systemd-boot + ext4** (no BIOS/legacy, no btrfs in MVP).

This is a minimal `archiso` profile skeleton.

## Build (on Arch)

```bash
sudo pacman -S --needed archiso
sudo mkarchiso -v -w /tmp/zentos-iso-work -o ./out ./iso/profile
```

## What the live ISO does (MVP)
- Boots UEFI via systemd-boot
- Autologins to root on tty1
- Shows a welcome prompt (`/usr/local/bin/zentos-live-welcome`)
- Offers to run `/opt/zentos/bin/zent install` if the repo is bundled at `/opt/zentos`

## Notes / next
- Bundle the ZentrOS repo into the image at `/opt/zentos` (airootfs or build step)
- Add proper archiso boot entries/hooks as needed for your archiso version
- Guided installer is a later version
