#!/usr/bin/env bash
# Install and enable the Matrix Morpheus GRUB theme on the Acer setup.
# Run as root: sudo bash acer-grub-theme.sh
set -euo pipefail

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
  echo "Run this script as root: sudo bash $0" >&2
  exit 1
fi

THEME_COMMIT="9ba13f6a478032e626b102fe2e8c57ccbfc2543e"
THEME_URL="https://github.com/Priyank-Adhav/Matrix-Morpheus-GRUB-Theme/archive/${THEME_COMMIT}.tar.gz"
GRUB_DEFAULT_FILE="/etc/default/grub"
GRUB_DIR="/boot/grub"
GRUB_CFG="${GRUB_DIR}/grub.cfg"
THEME_DIR="${GRUB_DIR}/themes/Matrix"
GRUB_D_ARCH="/etc/grub.d/15_uki"
GRUB_D_FIRMWARE="/etc/grub.d/30_uefi-firmware"
BACKUP_DIR="/var/backups/acer-grub"

log() { printf '\n==> %s\n' "$*"; }
die() { echo "$*" >&2; exit 1; }

[ -d "$GRUB_DIR" ] || die "$GRUB_DIR not found"
[ -f "$GRUB_DEFAULT_FILE" ] || die "$GRUB_DEFAULT_FILE not found"
command -v grub-mkconfig >/dev/null 2>&1 || die "grub-mkconfig not found"
command -v findmnt >/dev/null 2>&1 || die "findmnt not found"
command -v blkid >/dev/null 2>&1 || die "blkid not found"

mkdir -p "$BACKUP_DIR"
backup_once() {
  local file="$1" dest
  [ -e "$file" ] || return 0
  dest="${BACKUP_DIR}/$(basename "$file").orig"
  [ -e "$dest" ] || cp -a "$file" "$dest"
}
backup_once "$GRUB_DEFAULT_FILE"
backup_once "$GRUB_D_ARCH"

log "Installing Matrix Morpheus GRUB theme"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

if [ -n "${MATRIX_THEME_SRC:-}" ] && [ -f "${MATRIX_THEME_SRC}/Matrix/theme.txt" ]; then
  src="${MATRIX_THEME_SRC}/Matrix"
else
  curl -fsSL "$THEME_URL" -o "$tmp/theme.tar.gz"
  tar -xzf "$tmp/theme.tar.gz" -C "$tmp"
  src="$(find "$tmp" -maxdepth 2 -type d -name Matrix | head -n1)"
fi

[ -n "$src" ] && [ -f "$src/theme.txt" ] || die "Theme files not found"
[ -f "$src/icons/arch.png" ] || die "Arch icon not found in theme"
[ -f "$src/icons/windows.png" ] || die "Windows icon not found in theme"

rm -rf "$THEME_DIR"
mkdir -p "$(dirname "$THEME_DIR")"
cp -a "$src" "$THEME_DIR"
chmod -R a+rX "$THEME_DIR"

log "Detecting boot and Windows ESP filesystems"
BOOT_DEV="$(findmnt -no SOURCE /boot)" || die "Could not resolve the device mounted at /boot"
BOOT_UUID="$(blkid -s UUID -o value "$BOOT_DEV")"
[ -n "$BOOT_UUID" ] || die "Could not read the /boot filesystem UUID"
[ -f /boot/EFI/Linux/arch-linux.efi ] || echo "Warning: /boot/EFI/Linux/arch-linux.efi not found" >&2

WIN_UUID=""
if command -v efibootmgr >/dev/null 2>&1; then
  win_partuuid="$(efibootmgr -v 2>/dev/null | sed -n '/Windows Boot Manager/{s/.*HD([0-9]*,GPT,\([0-9a-fA-F-]*\).*/\1/p;q;}')"
  if [ -n "$win_partuuid" ] && [ -b "/dev/disk/by-partuuid/${win_partuuid}" ]; then
    WIN_UUID="$(blkid -s UUID -o value "/dev/disk/by-partuuid/${win_partuuid}")"
  fi
fi

log "Writing GRUB menu entries (Arch UKI + Windows)"
win_entry=""
if [ -n "$WIN_UUID" ]; then
  win_entry="
menuentry 'Windows Boot Manager' --class windows --class os \$menuentry_id_option 'windows-bootmgr' {
    insmod part_gpt
    insmod fat
    search --no-floppy --fs-uuid --set=root ${WIN_UUID}
    chainloader /EFI/Microsoft/Boot/bootmgfw.efi
}"
fi

{
  printf '%s\n' '#!/bin/sh' 'set -e' '' "cat <<'MENU_EOF'"
  cat <<EOF
menuentry 'Arch Linux' --class arch --class gnu-linux --class gnu --class os \$menuentry_id_option 'arch-uki' {
    insmod part_gpt
    insmod fat
    search --no-floppy --fs-uuid --set=root ${BOOT_UUID}
    chainloader /EFI/Linux/arch-linux.efi
}
EOF
  [ -n "$win_entry" ] && printf '%s\n' "$win_entry"
  printf '%s\n' 'MENU_EOF'
} > "$GRUB_D_ARCH"
chmod 755 "$GRUB_D_ARCH"

log "Updating /etc/default/grub"
set_grub_var() {
  local key="$1" value="$2"
  if grep -qE "^#?[[:space:]]*${key}=" "$GRUB_DEFAULT_FILE"; then
    sed -i -E "s|^#?[[:space:]]*${key}=.*|${key}=${value}|" "$GRUB_DEFAULT_FILE"
  else
    printf '%s=%s\n' "$key" "$value" >> "$GRUB_DEFAULT_FILE"
  fi
}
set_grub_var GRUB_THEME "\"${THEME_DIR}/theme.txt\""
set_grub_var GRUB_GFXMODE "1920x1080x32,1920x1080,auto"
set_grub_var GRUB_DISABLE_BOOTNEXT "true"

if [ -x "$GRUB_D_FIRMWARE" ]; then
  chmod -x "$GRUB_D_FIRMWARE"
fi

log "Regenerating GRUB configuration"
grub-mkconfig -o "$GRUB_CFG"
grub-script-check "$GRUB_CFG"

grep -q 'set theme=' "$GRUB_CFG" || die "GRUB theme was not written to grub.cfg"
grep -q 'class arch' "$GRUB_CFG" || die "Arch entry was not written to grub.cfg"

log "GRUB theme installed"
grep -E 'set theme=|menuentry |GRUB_THEME|GRUB_GFXMODE|GRUB_DISABLE_BOOTNEXT' "$GRUB_CFG" "$GRUB_DEFAULT_FILE" || true
