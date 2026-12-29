#!/usr/bin/env bash
# Acer user-level setup: AUR packages, chezmoi apply, theme and session helpers.
set -euo pipefail

if [ "$(id -u)" -eq 0 ]; then
  echo "Run this script as your normal user ($USER), not with sudo." >&2
  exit 1
fi

log() { printf '\n==> %s\n' "$*"; }

if ! command -v yay >/dev/null 2>&1; then
  echo "yay is required for AUR packages." >&2
  exit 1
fi

log "Installing AUR packages (Walker, Elephant providers, Catppuccin GTK theme)"
aur_packages=(
  walker-bin
  elephant-bin
  elephant-desktopapplications-bin
  elephant-runner-bin
  elephant-calc-bin
  elephant-clipboard-bin
  elephant-symbols-bin
  elephant-files-bin
  elephant-bluetooth-bin
  elephant-wireplumber-bin
  elephant-menus-bin
  elephant-providerlist-bin
  elephant-playerctl-bin
  zen-browser-bin
  mochawaita-gtk-theme-git
)
yay -S --noconfirm --needed "${aur_packages[@]}"

log "Applying chezmoi dotfiles"
chezmoi apply --force

log "Installing Doom Emacs if needed"
if [ ! -x "$HOME/.config/emacs/bin/doom" ]; then
  git clone --depth 1 https://github.com/doomemacs/doomemacs "$HOME/.config/emacs"
  DOOMPAGER=cat "$HOME/.config/emacs/bin/doom" install --no-config --no-env -!
elif [ ! -f "$HOME/.local/share/doom/profiles.el" ]; then
  DOOMPAGER=cat "$HOME/.config/emacs/bin/doom" sync
fi

log "Building user-local Yazi XDG portal file chooser if needed"
if [ ! -x "$HOME/.local/libexec/xdg-desktop-portal-termfilechooser" ] && command -v meson >/dev/null 2>&1 && command -v ninja >/dev/null 2>&1; then
  tmpdir="$(mktemp -d)"
  git clone --depth 1 https://github.com/hunkyburrito/xdg-desktop-portal-termfilechooser "$tmpdir/src"
  meson setup "$tmpdir/build" "$tmpdir/src" --prefix="$HOME/.local" -Dsystemd=enabled -Dman-pages=disabled
  meson compile -C "$tmpdir/build"
  meson install -C "$tmpdir/build"
  rm -rf "$tmpdir"
  systemctl --user daemon-reload || true
fi

log "Installing Yazi plugins from package.toml"
if command -v ya >/dev/null 2>&1 && [ -f "$HOME/.config/yazi/package.toml" ]; then
  (cd "$HOME/.config/yazi" && ya pkg install) || true
fi

log "Generating default Matugen palette"
"$HOME/.local/bin/theme-apply" --default

log "Preparing wallpaper directories and lock background"
mkdir -p "$HOME/Pictures/Wallpapers" "$HOME/Pictures/Screenshots"
"$HOME/.local/bin/wallpaper-set" restore

log "Checking installed commands"
for cmd in ghostty hyprlock hypridle swaybg waybar swaync walker elephant matugen greetd tuigreet nmcli wpctl brightnessctl grim slurp wl-copy cliphist zathura newsboat qalc; do
  if command -v "$cmd" >/dev/null 2>&1; then
    printf '  ok  %s\n' "$cmd"
  else
    printf '  MISSING  %s\n' "$cmd"
  fi
done

cat <<'EOF'

User setup complete.
Reboot to start Hyprland through greetd/tuigreet.
After reboot:
  - Super+Space: Walker launcher
  - Super+S: System Control
  - Super+N: notifications (SwayNC)
  - Super+/: searchable keybinding help
  - Super+Shift+W: wallpaper picker (put images in ~/Pictures/Wallpapers)
EOF
