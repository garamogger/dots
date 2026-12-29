#!/usr/bin/env bash
# Fix Acer Nitro AN515-58 panel brightness: internal display is on i915,
# while nvidia_wmi_ec_backlight is a non-functional WMI/EC node.
set -euo pipefail
if [ "${EUID:-$(id -u)}" -ne 0 ]; then
  echo "Run as root: sudo bash $0" >&2
  exit 1
fi
CMDLINE=/etc/kernel/cmdline
if [ -f "$CMDLINE" ]; then
  cp -a "$CMDLINE" "$CMDLINE.bak.$(date +%s)"
  if ! grep -qw 'acpi_backlight=native' "$CMDLINE"; then
    printf ' acpi_backlight=native' >> "$CMDLINE"
  fi
  echo "Updated $CMDLINE:"; cat "$CMDLINE"; echo
else
  echo "$CMDLINE not found; add acpi_backlight=native to your bootloader kernel parameters manually." >&2
  exit 1
fi
mkinitcpio -P
echo "Done. Reboot, then verify: ls /sys/class/backlight (expect intel_backlight)."
