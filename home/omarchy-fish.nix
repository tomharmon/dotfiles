{ lib, pkgs, ... }:
{
  # Bootstrap the host first; shared initialization then selects the managed PATH.
  programs.fish.shellInit = lib.mkBefore (builtins.readFile ../config/fish/omarchy.fish);

  xdg.configFile = {
    "bash/omarchy-fish.bash".source = ../config/bash/omarchy-fish.bash;
    # Fish's user conf.d overrides the official package's same-named snippet.
    "fish/conf.d/init.fish".source = ../config/fish/omarchy-init.fish;
    "fish/conf.d/mise-activate.fish".text = ''
      # Devenv owns project activation. Omarchy's mise wrappers remain available.
    '';
  };

  home.activation.omarchyFish = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    if [ -d /usr/share/omarchy ]; then
      run ${pkgs.bash}/bin/bash ${../scripts/setup-omarchy-fish.bash}
    fi
  '';
}
