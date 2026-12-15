#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="zentos"
iso_label="ZENTOS_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="ZentrOS"
iso_application="ZentrOS Live/Install ISO (MVP)"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="zentos"
buildmodes=('iso')
# UEFI-only MVP (systemd-boot). Adjust bootmodes if your archiso version expects different names.
bootmodes=('uefi.systemd-boot.esp' 'uefi.systemd-boot.eltorito')
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'xz' '-Xbcj' 'x86' '-b' '1M' '-Xdict-size' '1M')
bootstrap_tarball_compression=('zstd' '-c' '-T0' '--auto-threads=logical' '--long' '-19')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/root"]="0:0:750"
  ["/usr/local/bin/zentos-live-welcome"]="0:0:755"
)
