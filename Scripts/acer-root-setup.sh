#!/usr/bin/env bash
# Acer system-level setup (run with sudo).
# Invoked by Scripts/acer-setup.sh, or directly: sudo bash acer-root-setup.sh
set -euo pipefail

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
  echo "Run this script as root: sudo bash $0" >&2
  exit 1
fi

USER_NAME="garamogger"
HOME_DIR="/home/${USER_NAME}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

log() { printf '\n==> %s\n' "$*"; }

if ! id "$USER_NAME" >/dev/null 2>&1; then
  echo "User $USER_NAME not found" >&2
  exit 1
fi

log "Updating package databases and system"
pacman -Syu --noconfirm

log "Installing official packages"
packages=(
  age
  base-devel
  openssh
  ghostty
  greetd
  greetd-tuigreet
  hyprlock
  hypridle
  hyprpolkitagent
  xdg-desktop-portal-hyprland
  xdg-desktop-portal-gtk
  swaybg
  matugen
  networkmanager
  bluez
  bluez-utils
  power-profiles-daemon
  brightnessctl
  keyd
  playerctl
  grim
  slurp
  swayosd
  satty
  smem
  cmake
  gopls
  graphviz
  libinih
  meson
  ninja
  wl-clipboard
  cliphist
  libqalculate
  fd
  zathura
  zathura-pdf-poppler
  newsboat
  ttf-jetbrains-mono-nerd
  noto-fonts-emoji
  xdg-user-dirs
  vulkan-intel
)
if lspci -nn 2>/dev/null | grep -qi 'NVIDIA'; then
  packages+=(nvidia-open)
fi
pacman -S --noconfirm --needed "${packages[@]}"

log "Configuring English terminal locale and ABNT2 console keymap"
if [ -f /etc/locale.gen ]; then
  sed -i 's/^#en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
fi
locale-gen
localectl set-locale LANG=en_US.UTF-8
localectl set-keymap br-abnt2
timedatectl set-timezone America/Sao_Paulo

log "Setting zsh as login shell and adding Acer groups"
chsh -s /usr/bin/zsh "$USER_NAME"
usermod -aG video "$USER_NAME"

log "Configuring keyd CapsLock/Escape swap"
mkdir -p /etc/keyd
if [ ! -f /etc/keyd/default.conf ]; then
  cat > /etc/keyd/default.conf <<'EOF'
[ids]
*

[main]
capslock = escape
escape = capslock
EOF
fi
systemctl enable keyd.service

log "Configuring greetd + tuigreet"
mkdir -p /etc/greetd
[ -f /etc/greetd/config.toml ] && cp -a /etc/greetd/config.toml "/etc/greetd/config.toml.acer-bak.$(date +%s)"
cat > /etc/greetd/config.toml <<'EOF'
[terminal]
vt = 1

[default_session]
command = "tuigreet --time --remember --remember-user-session --asterisks --cmd /usr/bin/start-hyprland"
user = "greeter"
EOF
systemctl enable greetd.service
systemctl disable getty@tty1.service 2>/dev/null || true

log "Configuring system services"
systemctl daemon-reload
systemctl enable NetworkManager.service
systemctl disable iwd.service 2>/dev/null || true
systemctl enable bluetooth.service
systemctl enable power-profiles-daemon.service

log "Configuring lid-close lock"
mkdir -p /etc/systemd/logind.conf.d
cat > /etc/systemd/logind.conf.d/90-acer-lid.conf <<'EOF'
[Login]
HandleLidSwitch=lock
HandleLidSwitchExternalPower=lock
HandleLidSwitchDocked=ignore
EOF
systemctl daemon-reload

if lspci -nn 2>/dev/null | grep -qi 'NVIDIA'; then
  log "Configuring NVIDIA open driver for Wayland (Hyprland)"
  cat > /etc/modprobe.d/90-nvidia-acer.conf <<'EOF'
options nvidia_drm modeset=1 fbdev=1
EOF

  if [ -f /etc/kernel/cmdline ]; then
    cp -a /etc/kernel/cmdline "/etc/kernel/cmdline.acer-bak.$(date +%s)"
    if ! grep -q 'nvidia_drm.modeset=1' /etc/kernel/cmdline; then
      printf ' nvidia_drm.modeset=1 nvidia_drm.fbdev=1' >> /etc/kernel/cmdline
    fi
    if ! grep -qw 'acpi_backlight=native' /etc/kernel/cmdline; then
      printf ' acpi_backlight=native' >> /etc/kernel/cmdline
    fi
  fi

  mkdir -p /etc/mkinitcpio.conf.d
  cat > /etc/mkinitcpio.conf.d/90-nvidia-acer.conf <<'EOF'
MODULES=(nvidia nvidia_modeset nvidia_uvm nvidia_drm)
EOF

  log "Rebuilding initramfs/UKI"
  mkinitcpio -P
fi

if [ -d /boot/grub ]; then
  log "Installing Matrix Morpheus GRUB theme"
  bash "$SCRIPT_DIR/acer-grub-theme.sh"
fi

log "System setup complete"
cat <<EOF

Next steps:
  1. As '$USER_NAME' (not root), run:
       bash "$SCRIPT_DIR/acer-user-setup.sh"
     This installs the AUR packages (Walker/Elephant/gtk theme), reapplies chezmoi
     and regenerates the theme.
  2. Reboot to activate the NVIDIA driver, greetd/tuigreet, NetworkManager and
     the logind lid lock. Your current iwd network remains up until reboot; after
     reboot reconnect with: nmcli device wifi connect "<SSID>" --ask
  3. Set your timezone if it is not UTC: sudo timedatectl set-timezone <Zone>
EOF
