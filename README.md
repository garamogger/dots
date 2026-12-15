# dots
Personal dotfiles managed with [chezmoi](https://chezmoi.io).

## Usage
```sh
chezmoi diff      # preview changes
chezmoi apply     # apply configs to $HOME
chezmoi edit ~/.zshrc
chezmoi cd        # work in this repo
```

## Notes
- Secrets (`~/.config/opencode/service.json`) are age-encrypted in this repo.
  The age identity lives outside the repo at `~/.config/age/keys.txt` — back it up
  separately; it is required to decrypt on a new machine.
- Large binaries, package-manager symlinks and runtime caches under
  `~/.local/bin`, `~/.config/*/plugins`, logs, etc. are intentionally not tracked.
- New machine: install `chezmoi`, place the age identity at
  `~/.config/age/keys.txt`, then `chezmoi init --apply git@github.com:garamogger/dots.git`.
