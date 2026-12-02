#!/usr/bin/env bash
set -euo pipefail

config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/ghostty"
config="$config_dir/config"
if [[ -e $config_dir/config.ghostty || -L $config_dir/config.ghostty ]]; then
  config="$config_dir/config.ghostty"
fi
defaults=${1:-/usr/share/omarchy/config/ghostty/config}
include='config-file = dotfiles.conf'

if [[ -L $config || -L $config_dir ]]; then
  echo 'Refusing to modify a symlink-managed Ghostty config; add the dotfiles.conf include in its owning configuration.' >&2
  exit 1
fi
if [[ -f $config ]] && grep -Fqx -- "$include" "$config"; then
  exit 0
fi

mkdir -p -- "$config_dir"
if [[ -f $config ]]; then
  backup=$(mktemp "$config.before-dotfiles.XXXXXXXX")
  cp -p -- "$config" "$backup"
  printf 'Backed up Ghostty configuration to %s\n' "$backup"
else
  cp -- "$defaults" "$config"
fi

printf '\n# Personal settings managed by Home Manager.\n%s\n' "$include" >> "$config"
