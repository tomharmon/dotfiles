{ lib }:
let
  subcommands = command: names: map (name: "${command} ${name}") names;
  commands = [
    "pwd" "ls" "eza" "cat" "head" "tail" "wc" "stat" "readlink"
    "realpath" "basename" "dirname" "du" "df" "dust" "tokei" "uname"
    "hostname" "whoami" "id" "file" "just"
  ]
  ++ subcommands "git" [
    "status" "diff" "log" "show" "rev-parse" "ls-files" "ls-tree"
    "cat-file" "blame" "shortlog" "describe" "add" "clone" "fetch"
  ]
  ++ subcommands "cargo" [
    "build" "check" "test" "clippy" "fmt" "doc" "bench" "run" "metadata"
    "tree" "expand" "nextest" "leptos" "make" "add" "remove" "update"
  ]
  ++ lib.concatMap (command: subcommands command [
    "build" "shell" "test" "up" "down" "info" "search" "allow" "revoke"
    "version" "tasks" "update"
  ]) [ "devenv" "devenv --no-tui" ]
  ++ subcommands "devenv machines" [ "info" "check" "status" ]
  ++ lib.concatMap (command: subcommands command [
    "build" "develop" "eval" "run" "shell" "flake" "fmt" "path-info" "hash" "search"
  ]) [
    "nix"
    "nix --extra-experimental-features 'nix-command flakes'"
  ]
  ++ [ "nix repl" "nix-store --query" ]
  ++ subcommands "pnpm" [
    "run" "exec" "test" "build" "lint" "dev" "format" "typecheck" "check" "why" "list"
  ]
  ++ lib.concatMap (command: subcommands command [
    "run" "test" "build" "lint" "dev" "format" "typecheck" "check"
  ]) [ "pnpm -r" "pnpm --recursive" ]
  ++ subcommands "docker" [
    "ps" "info" "version" "images" "logs" "inspect" "stats" "top" "events"
    "port" "build" "run" "exec" "pull" "tag" "create" "start"
  ]
  ++ subcommands "docker compose" [
    "build" "up" "ps" "logs" "config" "version" "images" "pull" "run"
    "exec" "create" "start" "ls"
  ]
  ++ subcommands "docker buildx" [ "build" "bake" "ls" "inspect" "version" ]
  ++ subcommands "docker context" [ "ls" "show" "inspect" ]
  ++ lib.concatMap (command: subcommands command [
    "view" "list" "status" "checks" "diff"
  ]) [ "gh pr" "gh issue" ]
  ++ [ "gh repo view" ]
  ++ subcommands "systemctl --user" [ "status" "show" "is-active" "is-enabled" ];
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
