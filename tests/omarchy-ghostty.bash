#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
setup=${1:-$root/scripts/setup-omarchy-ghostty.bash}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
export HOME="$scratch/home"
export XDG_CONFIG_HOME="$HOME/custom-config"
config="$XDG_CONFIG_HOME/ghostty/config"
mkdir -p "$(dirname "$config")"
printf 'font-family = "Native Font"\nconfig-file = ?theme.conf\n' > "$scratch/defaults"

bash "$setup" "$scratch/defaults"
grep -Fqx 'font-family = "Native Font"' "$config"
grep -Fqx 'config-file = dotfiles.conf' "$config"
cp "$config" "$scratch/installed"
bash "$setup" "$scratch/defaults"
cmp "$scratch/installed" "$config"

# Native edits survive, including after an explicit native config refresh.
cp "$scratch/defaults" "$config"
printf 'font-size = 14\n' >> "$config"
cp "$config" "$scratch/original"
bash "$setup" "$scratch/defaults"
backups=("$config".before-dotfiles.*)
[[ ${#backups[@]} == 1 ]]
cmp "$scratch/original" "${backups[0]}"
grep -Fqx 'font-size = 14' "$config"

mkdir -p "$scratch/linked/ghostty"
ln -s "$scratch/original" "$scratch/linked/ghostty/config"
if XDG_CONFIG_HOME="$scratch/linked" bash "$setup" "$scratch/defaults"; then
  echo 'Setup must not rewrite a symlink-managed Ghostty config' >&2
  exit 1
fi
cmp "$scratch/original" "${backups[0]}"
mkdir -p "$scratch/linked-dir"
ln -s "$XDG_CONFIG_HOME/ghostty" "$scratch/linked-dir/ghostty"
if XDG_CONFIG_HOME="$scratch/linked-dir" bash "$setup" "$scratch/defaults"; then
  echo 'Setup must not rewrite a symlink-managed Ghostty directory' >&2
  exit 1
fi

# Newer Ghostty also accepts config.ghostty; never leave its active file unbridged.
cp "$scratch/defaults" "$XDG_CONFIG_HOME/ghostty/config.ghostty"
cp "$config" "$scratch/legacy"
bash "$setup" "$scratch/defaults"
grep -Fqx 'config-file = dotfiles.conf' "$XDG_CONFIG_HOME/ghostty/config.ghostty"
cmp "$scratch/legacy" "$config"
bash -n "$setup"
printf 'Omarchy Ghostty integration checks passed\n'
