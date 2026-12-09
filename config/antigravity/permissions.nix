{ lib }:
let
  commands = import ../agent-commands.nix { inherit lib; };
in
{
  allow = map (command: "command(${command})") commands;
  ask = [ ];
  deny = [
    "read_file(.env)"
    "read_file(.env.*)"
    "write_file(.env)"
    "write_file(.env.*)"
  ];
}
