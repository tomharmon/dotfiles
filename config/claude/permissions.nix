{ lib }:
let
  commands = import ../agent-commands.nix { inherit lib; };
in
{
  defaultMode = "auto";
  # A space before * keeps the command-name boundary, and also matches no args.
  allow = map (command: "Bash(${command} *)") commands;
  # Ask means a human checkpoint in Claude, not automatic classifier review.
  ask = [ ];
  deny = [
    "Read(./.env)"
    "Read(./.env.*)"
    "Edit(./.env)"
    "Edit(./.env.*)"
  ];
}
