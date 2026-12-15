#!/bin/bash

# List of programs to install
programs=(
  "kitty"
  "yazi"
  "newsboat"
  "cmus"
  "librewolf"
  "mullvad-browser"
  "brave-browser"
  "emacs"
  "grim"
  "slurp"
  "wl-copy"
  "dmenu"
  "rofi"
  "hyprlock"
  "wpctl"
  "brightnessctl"
  "playerctl"
)

# Update the system DNF repositories
sudo dnf check-update

# Iterate over programs and attempt installation
for program in "${programs[@]}"; do
  echo "Checking and installing: $program"
  if sudo dnf list $program > /dev/null 2>&1; then
    sudo dnf install -y $program && echo "$program installed successfully."
  else
    echo "$program not found in repositories. Skipping."
  fi
done

echo "Installation process completed!"

