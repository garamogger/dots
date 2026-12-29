#!/usr/bin/env bash
# One-shot Acer bootstrap. Run as garamogger (not with sudo):
#   bash ~/.local/share/chezmoi/Scripts/acer-setup.sh
set -euo pipefail

if [ "$(id -u)" -eq 0 ]; then
  echo "Run as your normal user; the root part will call sudo." >&2
  exit 1
fi

DIR="$(cd "$(dirname "$0")" && pwd)"
sudo bash "$DIR/acer-root-setup.sh"
bash "$DIR/acer-user-setup.sh"
