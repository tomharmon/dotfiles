{ config, lib, pkgs, ... }:
let
  fgExec = pkgs.writeShellApplication {
    name = "dotfiles-fg-exec";
    runtimeInputs = [ pkgs.python3 ];
    text = ''
      exec python3 ${../scripts/fg-exec.py} "$@"
    '';
  };
in
{
  home.packages = [ fgExec ];

  programs.fish = {
    enable = true;
    package = pkgs.fish;
    shellInit = ''
      fish_add_path --path --append "$HOME/.cargo/bin" "$HOME/.local/bin" "$HOME/.docker/bin" "$HOME/.lmstudio/bin"
      if not set -q DEVENV_PROFILE
          fish_add_path --path --prepend ${lib.escapeShellArg "${config.home.profileDirectory}/bin"}
          fish_add_path --path --prepend "$HOME/.local/share/mbx/bin"
      end
    '';
    interactiveShellInit =
      builtins.readFile ../config/fish/theme.fish + "\n"
      + builtins.readFile ../config/fish/interactive.fish;
    shellAliases = {
      vim = "nvim";
      csr = "cargo sweep --recursive --time 30 .";
      ga = "git add -u";
      gc = "git commit";
      gco = "git checkout";
      gp = "git pull --rebase";
      gl = "git log --all --decorate --oneline --graph";
      gs = "git status";
      gr = "git reset --soft";
      gd = "git diff";
      gu = "git reset --soft HEAD~1";
      ls = "eza --classify=always --long --git-ignore";
      la = "eza -la";
      lt = "eza -laT -L 3 -I .git\\|.idea\\|target --git-ignore";
      ".." = "cd ..";
      "..." = "cd ../..";
      "...." = "cd ../../..";
      j = "z";
      ji = "zi";
    };
  };

  programs.direnv = {
    enable = true;
    enableFishIntegration = true;
    enableBashIntegration = false;
    enableZshIntegration = false;
    # Devenv keeps its native auto-activation; direnv handles .envrc files.
    nix-direnv.enable = false;
  };

  programs.starship = {
    enable = true;
    enableFishIntegration = true;
    settings = builtins.fromTOML (builtins.readFile ../config/starship.toml);
  };

  home.sessionVariables = {
    PNPM_HOME = if pkgs.stdenv.hostPlatform.isDarwin then
      "${config.home.homeDirectory}/Library/pnpm"
    else
      "${config.home.homeDirectory}/.local/share/pnpm";
  } // lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
    BARTIB_FILE = "${config.home.homeDirectory}/.bartib/activities.bartib";
    KUBECONFIG = "${config.home.homeDirectory}/.kube/k3s-ci.yaml";
  };

  programs.zoxide = {
    enable = true;
    enableFishIntegration = true;
  };

  # conf.d runs before the generated config and its session setup.
  xdg.configFile."fish/conf.d/00-nix.fish".text = ''
    if not set -q __ETC_PROFILE_NIX_SOURCED; and test -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
        source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
    end
  '';

  xdg.configFile."fish/functions/pbcopy.fish".source = ../config/fish/functions/pbcopy.fish;
}
