#!/usr/bin/env bash
set -euo pipefail

action=${1:-check}
case "$action" in
  check) operation='verify' ;;
  reconcile) operation='reconcile' ;;
  upgrade|capture)
    [[ -n ${2:-} && -f $2/config/nvim/lazy-lock.json ]] || {
      echo 'Usage: neovim-plugins.bash upgrade|capture /path/to/dotfiles' >&2
      exit 2
    }
    export DOTFILES_NVIM_EXPORT
    DOTFILES_NVIM_EXPORT=$(cd -- "$2" && pwd)
    operation=$action
    ;;
  *) echo 'Usage: neovim-plugins.bash [check|reconcile|upgrade|capture]' >&2; exit 2 ;;
esac

export DOTFILES_NVIM_ACTION="$operation"
export DOTFILES_NVIM_CONTROLLER="${DOTFILES_NVIM_CONTROLLER:-$(dirname -- "${BASH_SOURCE[0]}")/neovim-plugins.lua}"
nvim --headless -i NONE -c 'lua dofile(vim.env.DOTFILES_NVIM_CONTROLLER)' -c qa
