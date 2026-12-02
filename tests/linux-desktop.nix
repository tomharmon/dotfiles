let
  linux = import ../home/linux.nix {
    config.home.profileDirectory = "/test/profile";
    lib.mkDefault = value: value;
  };
  tools = import ../home/tools.nix {
    pkgs = { less = "less"; stdenv.hostPlatform.isDarwin = false; };
    lib.optionalAttrs = condition: value: if condition then value else { };
  };
  mac = import ../home/mac.nix {
    config.home.profileDirectory = "/test/profile";
    pkgs = { _1password-cli = "op"; cocoapods = "cocoapods"; docker-client = "docker-client"; };
  };
  commonSource = builtins.readFile ../home/common.nix;
  readPackages = path:
    builtins.filter (line: line != "")
      (builtins.filter builtins.isString (builtins.split "\n" (builtins.readFile path)));
  native = readPackages ../packages/arch-desktop.txt;
  aur = readPackages ../packages/arch-desktop-aur.txt;
in
assert !(linux.home ? packages);
assert linux.targets.genericLinux.enable;
assert !linux.targets.genericLinux.gpu.enable;
assert !(builtins.elem ../home/omarchy-fish.nix linux.imports);
assert !(builtins.elem ../home/docker-linux.nix linux.imports);
assert readPackages ../packages/omarchy-shell.txt == [ "omarchy-fish" ];
assert tools.programs.zed-editor.package == null;
assert tools.programs.zed-editor.enable;
assert linux.xdg.desktopEntries.figma.exec == "google-chrome-stable --app=https://www.figma.com/";
assert linux.xdg.desktopEntries.figma.settings.TryExec == "google-chrome-stable";
assert native == [ "element-desktop" "firefox" "ghostty" "obsidian" "signal-desktop" "ttf-hack-nerd" "zed" ];
assert aur == [ "1password" "1password-cli" "google-chrome" "hex-bin" "spotify" "visual-studio-code-bin" ];
assert builtins.elem "op" mac.home.packages;
assert builtins.replaceStrings [ "_1password-cli" ] [ "" ] commonSource == commonSource;
true
