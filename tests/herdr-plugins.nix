{ pkgs }:
let
  mock = pkgs.writeShellScriptBin "herdr" ''
    if [[ "$*" == 'plugin list --json' ]]; then
      cat "$HERDR_INSTALLED"
    elif [[ "$1 $2 $3 $4" == 'plugin install --yes --ref' ]]; then
      [[ -z ''${FAIL_INSTALL:-} ]] || exit 42
      printf '%s\n' "$6@$5" >> "$HERDR_CALLS"
      id=$(jq -r --arg source "$6" '.plugins[] | select(.source == $source).id' "$DOTFILES_HERDR_LOCK")
      updated=$(jq --arg id "$id" --arg source "$6" --arg revision "$5" '
        (.result.plugins | map(select(.plugin_id == $id)) | .[0]) as $old |
        (if $old == null then true else $old.enabled end) as $enabled |
        .result.plugins = ([.result.plugins[] | select(.plugin_id != $id)] + [{
          plugin_id: $id, enabled: $enabled,
          source: {kind:"github", owner:($source | split("/")[0]), repo:($source | split("/")[1]),
            resolved_commit:$revision, requested_ref:$revision}
        }])' "$HERDR_INSTALLED")
      printf '%s\n' "$updated" > "$HERDR_INSTALLED"
    else
      exit 1
    fi
  '';
  git = pkgs.writeShellScriptBin "git" ''
    [[ "$1" == ls-remote ]] || exit 1
    [[ -z ''${FAIL_GIT:-} ]] || exit 1
    printf '%040d\t%s\n' 1 "$4"
  '';
in
pkgs.runCommand "dotfiles-herdr-plugins-check" {
  nativeBuildInputs = [ pkgs.bash pkgs.jq pkgs.gawk mock git ];
} ''
  export installed="$TMPDIR/installed.json" calls="$TMPDIR/calls"
  export HERDR_INSTALLED="$installed" HERDR_CALLS="$calls"
  export DOTFILES_HERDR_LOCK="$TMPDIR/herdr.lock.json"
  cp ${../plugins/herdr.lock.json} "$DOTFILES_HERDR_LOCK"
  chmod u+w "$DOTFILES_HERDR_LOCK"
  printf '{"result":{"plugins":[]}}' > "$installed"
  : > "$calls"
  if bash ${../scripts/herdr-plugins.bash} check; then exit 1; fi
  test ! -s "$calls"
  bash ${../scripts/herdr-plugins.bash} reconcile
  test "$(wc -l < "$calls")" = 1
  bash ${../scripts/herdr-plugins.bash} reconcile
  test "$(wc -l < "$calls")" = 1

  # Existing-machine revisions and mutable plugin settings are separate concerns.
  jq '.result.plugins[0].enabled = false | .result.plugins[0].source.resolved_commit = "old" |
    .result.plugins += [{plugin_id:"local.extra",source:{kind:"local"},enabled:true}]' "$installed" > "$TMPDIR/old"
  mv "$TMPDIR/old" "$installed"
  printf 'theme = "my-local-theme"\n' > "$TMPDIR/settings.toml"
  cp "$TMPDIR/settings.toml" "$TMPDIR/settings.before"
  bash ${../scripts/herdr-plugins.bash} reconcile
  bash ${../scripts/herdr-plugins.bash} check
  jq -e '.result.plugins | any(.plugin_id == "local.extra")' "$installed"
  jq -e '.result.plugins | any(.plugin_id == "rjyo.window-title-sync" and .enabled == false)' "$installed"
  cmp "$TMPDIR/settings.before" "$TMPDIR/settings.toml"

  jq '(.result.plugins[] | select(.plugin_id == "rjyo.window-title-sync") | .source.kind) = "local"' "$installed" > "$TMPDIR/local"
  mv "$TMPDIR/local" "$installed"
  cp "$installed" "$TMPDIR/local.before"
  if bash ${../scripts/herdr-plugins.bash} reconcile; then exit 1; fi
  cmp "$installed" "$TMPDIR/local.before"

  printf 'broken-json' > "$installed"
  if bash ${../scripts/herdr-plugins.bash} reconcile; then exit 1; fi
  printf '{"result":{"plugins":[]}}' > "$installed"
  if FAIL_INSTALL=1 bash ${../scripts/herdr-plugins.bash} reconcile; then exit 1; fi

  cp "$DOTFILES_HERDR_LOCK" "$TMPDIR/lock.before"
  if FAIL_GIT=1 bash ${../scripts/herdr-plugins.bash} upgrade; then exit 1; fi
  cmp "$DOTFILES_HERDR_LOCK" "$TMPDIR/lock.before"
  bash ${../scripts/herdr-plugins.bash} upgrade
  jq -e 'all(.plugins[]; .revision == "0000000000000000000000000000000000000001")' "$DOTFILES_HERDR_LOCK"

  # Installed controllers read immutable defaults but upgrade a writable checkout.
  if DOTFILES_HERDR_LOCK=${../plugins/herdr.lock.json} bash ${../scripts/herdr-plugins.bash} upgrade; then exit 1; fi
  mkdir -p "$TMPDIR/checkout/plugins"
  cp ${../plugins/herdr.lock.json} "$TMPDIR/checkout/plugins/herdr.lock.json"
  chmod u+w "$TMPDIR/checkout/plugins/herdr.lock.json"
  DOTFILES_HERDR_LOCK=${../plugins/herdr.lock.json} bash ${../scripts/herdr-plugins.bash} upgrade "$TMPDIR/checkout"
  jq -e 'all(.plugins[]; .revision == "0000000000000000000000000000000000000001")' "$TMPDIR/checkout/plugins/herdr.lock.json"
  touch "$out"
''
