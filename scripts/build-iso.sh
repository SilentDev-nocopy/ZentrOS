#!/usr/bin/env bash
set -euo pipefail

# Build ZentrOS ISO (MVP, UEFI + systemd-boot).
# This script is intended to run on Arch Linux.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"

PROFILE_DIR="$ROOT_DIR/iso/profile"
WORK_DIR="/tmp/zentos-iso-work"
OUT_DIR="$ROOT_DIR/out"

usage() {
  cat <<'EOF'
Usage: scripts/build-iso.sh [--profile DIR] [--work DIR] [--out DIR]

Builds the ZentrOS archiso image and bundles the repo into /opt/zentos in airootfs.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --profile) PROFILE_DIR="$2"; shift 2 ;;
    --work) WORK_DIR="$2"; shift 2 ;;
    --out) OUT_DIR="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown arg: $1" >&2; usage; exit 2 ;;
  esac
done

command -v mkarchiso >/dev/null 2>&1 || { echo "mkarchiso not found. Install 'archiso'." >&2; exit 1; }
command -v rsync >/dev/null 2>&1 || { echo "rsync not found. Install 'rsync'." >&2; exit 1; }
[[ -d "$PROFILE_DIR" ]] || { echo "Profile dir not found: $PROFILE_DIR" >&2; exit 1; }

TMP_PROFILE="$(mktemp -d /tmp/zentos-archiso-profile.XXXXXX)"
cleanup() { rm -rf "$TMP_PROFILE"; }
trap cleanup EXIT

echo "[zentos-iso] Preparing profile: $TMP_PROFILE"
rsync -a --delete "$PROFILE_DIR/" "$TMP_PROFILE/"

# Bundle ZentrOS repo into live image at /opt/zentos
mkdir -p "$TMP_PROFILE/airootfs/opt/zentos"
echo "[zentos-iso] Bundling repo into /opt/zentos"
rsync -a --delete \
  --exclude '.git/' \
  --exclude 'out/' \
  --exclude '.tmp/' \
  "$ROOT_DIR/" "$TMP_PROFILE/airootfs/opt/zentos/"

mkdir -p "$OUT_DIR"
echo "[zentos-iso] Building ISO..."
echo "  profile: $PROFILE_DIR"
echo "  work:    $WORK_DIR"
echo "  out:     $OUT_DIR"

if [[ ${EUID:-$(id -u)} -eq 0 ]]; then
  mkarchiso -v -w "$WORK_DIR" -o "$OUT_DIR" "$TMP_PROFILE"
else
  sudo mkarchiso -v -w "$WORK_DIR" -o "$OUT_DIR" "$TMP_PROFILE"
fi

echo "[zentos-iso] Done. Output in: $OUT_DIR"
