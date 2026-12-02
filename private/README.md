# private/

Machine-local configuration that stays out of git. Everything here except this
README is gitignored.

| File      | Read by        | If missing                                              |
|-----------|----------------|---------------------------------------------------------|
| `ssh.nix` | `home/ssh.nix` | Build warns; `~/.ssh/config` has only `github.com` and the shared crypto policy. |

`ssh.nix` is a Home Manager module that adds homelab hosts:

```nix
{
  programs.ssh.settings = {
    myhost = {
      HostName = "myhost.example.internal";
      User = "me";
      IdentityFile = "~/.ssh/id_ed25519";
      IdentitiesOnly = true;
    };
  };
}
```

Copy it between machines out of band (for example over `scp` or a password
manager); it is not synced by this repository.
