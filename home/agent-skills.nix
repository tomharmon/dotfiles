{ lib }:
let
  manifest = builtins.fromJSON (builtins.readFile ../.claude-plugin/marketplace.json);

  skillsFromPlugin =
    plugin:
    let
      relSource = lib.removePrefix "./" plugin.source;
      skillsDir = ../. + "/${relSource}/skills";
      entries = builtins.readDir skillsDir;
    in
    lib.filter (item: item != null) (
      lib.mapAttrsToList (
        name: kind:
        if kind == "directory" && builtins.pathExists (skillsDir + "/${name}/SKILL.md") then
          lib.nameValuePair name (skillsDir + "/${name}")
        else
          null
      ) entries
    );

  allEntries = lib.concatMap skillsFromPlugin manifest.plugins;
  allNames = map (entry: entry.name) allEntries;
in
assert lib.assertMsg (allEntries != [ ]) "agent-skills catalog must not be empty";
assert lib.assertMsg (lib.length allNames == lib.length (lib.unique allNames))
  "agent-skills catalog contains duplicate skill names across marketplace plugins";
builtins.listToAttrs allEntries
