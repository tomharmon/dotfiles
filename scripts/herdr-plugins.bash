#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
manifest=${DOTFILES_HERDR_LOCK:-$root/plugins/herdr.lock.json}
action=${1:-check}
usage='Usage: herdr-plugins.bash [check|reconcile|upgrade] [dotfiles-checkout-for-upgrade]'
case "$action" in check|reconcile|upgrade) ;; *) echo "$usage" >&2; exit 2 ;; esac
if (( $# > 2 )) || { [[ -n ${2:-} ]] && [[ $action != upgrade ]]; }; then
  echo "$usage" >&2
  exit 2
fi
if [[ $action == upgrade && -n ${2:-} ]]; then
  manifest="$2/plugins/herdr.lock.json"
fi

jq -e '.version == 1 and (.plugins | type == "array") and
  ([.plugins[].id] | length == (unique | length)) and
  all(.plugins[]; (.id | test("^[A-Za-z0-9_.:-]+$")) and
    (.source | test("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$")) and
    (.revision | test("^[a-f0-9]{40}$")) and
    (.updateRef | test("^refs/(heads|tags)/[A-Za-z0-9_./-]+$")))' "$manifest" >/dev/null

if [[ $action == upgrade ]]; then
  if [[ -L $manifest || ! -w $manifest || ! -w $(dirname -- "$manifest") ]]; then
    echo 'Upgrade requires a writable checkout: dotfiles-herdr-plugins upgrade /path/to/dotfiles' >&2
    exit 1
  fi
  temporary=$(mktemp "$manifest.XXXXXXXX")
  trap 'rm -f -- "$temporary"' EXIT
  cp -- "$manifest" "$temporary"
  while IFS=$'\t' read -r id source ref; do
    resolved=$(git ls-remote --exit-code "https://github.com/$source.git" "$ref")
    revision=$(printf '%s\n' "$resolved" | awk 'NR == 1 {print $1}')
    [[ $revision =~ ^[a-f0-9]{40}$ ]] || { echo "Cannot resolve $source $ref" >&2; exit 1; }
    updated=$(jq --arg id "$id" --arg revision "$revision" '(.plugins[] | select(.id == $id)).revision = $revision' "$temporary")
    printf '%s\n' "$updated" > "$temporary"
  done < <(jq -r '.plugins[] | [.id,.source,.updateRef] | @tsv' "$manifest")
  mv -- "$temporary" "$manifest"
  exit 0
fi

installed=$(herdr plugin list --json)
jq -e '.result.plugins | type == "array"' <<< "$installed" >/dev/null
failed=0
while IFS=$'\t' read -r id source revision; do
  existing=$(jq -c --arg id "$id" '[.result.plugins[] | select(.plugin_id == $id)] | if length <= 1 then .[0] else error("duplicate plugin id") end' <<< "$installed")
  if jq -e --arg revision "$revision" --arg source "$source" '
    .source.kind == "github" and (.source.owner + "/" + .source.repo) == $source and
    .source.resolved_commit == $revision and .source.requested_ref == $revision' <<< "$existing" >/dev/null; then
    printf 'OK %s %s\n' "$id" "$revision"
    continue
  fi
  if [[ $existing != null ]] && ! jq -e --arg source "$source" '.source.kind == "github" and (.source.owner + "/" + .source.repo) == $source' <<< "$existing" >/dev/null; then
    echo "Refusing to replace a local or differently sourced plugin: $id" >&2
    failed=1
    continue
  fi
  if [[ $action == check ]]; then
    echo "DRIFT $id (run reconcile)" >&2
    failed=1
    continue
  fi
  # Native reinstall retains per-plugin settings/state and the existing enabled flag.
  herdr plugin install --yes --ref "$revision" "$source"
  actual=$(herdr plugin list --json)
  jq -e --arg id "$id" --arg revision "$revision" '.result.plugins | any(.plugin_id == $id and .source.resolved_commit == $revision and .source.requested_ref == $revision)' <<< "$actual" >/dev/null
done < <(jq -r '.plugins[] | [.id,.source,.revision] | @tsv' "$manifest")
exit "$failed"
