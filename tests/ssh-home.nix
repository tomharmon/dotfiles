{ pkgs, homeManager }:
let
  home = (homeManager.lib.homeManagerConfiguration {
    inherit pkgs;
    modules = [ ../home/ssh.nix {
      home.username = "test";
      home.homeDirectory = "/tmp/test";
      home.stateVersion = "26.05";
    } ];
  }).config;
  sshConfig = home.home.file.".ssh/config".text;
in
assert builtins.all (entry: entry.assertion) home.assertions;
pkgs.runCommand "dotfiles-ssh-home-check" {
  nativeBuildInputs = [ pkgs.openssh pkgs.gnugrep ];
} ''
  cat > "$TMPDIR/ssh_config" <<'EOF'
${sshConfig}
EOF

  for host in github.com homelab-alias example.com; do
    cfg="$(ssh -F "$TMPDIR/ssh_config" -G "$host")"
    for opt in hostkeyalgorithms pubkeyacceptedalgorithms casignaturealgorithms kexalgorithms ciphers macs; do
      line="$(printf '%s\n' "$cfg" | grep -E "^$opt ")"
      printf '%s\n' "$line" | grep -qi "rsa" && { echo "RSA found in $host $line" >&2; exit 1; }
      printf '%s\n' "$line" | grep -qi "sha1" && { echo "SHA-1 found in $host $line" >&2; exit 1; }
    done
    printf '%s\n' "$cfg" | grep -qE '^kexalgorithms mlkem768x25519-sha256,'
    printf '%s\n' "$cfg" | grep -qE '^ciphers chacha20-poly1305@openssh\.com,aes256-gcm@openssh\.com,aes128-gcm@openssh\.com$'
  done

  # Host * must appear last so per-host overrides can take precedence.
  last_host="$(grep -E '^Host ' "$TMPDIR/ssh_config" | tail -n 1)"
  [ "$last_host" = "Host *" ]

  touch "$out"
''
