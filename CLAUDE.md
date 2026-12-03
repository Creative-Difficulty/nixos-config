# nixos-config

- Anything that can live in a file under `dotfiles/` goes there, not into Nix. This includes files outside `.config`, such as `dotfiles/linux/.ssh/authorized_keys`. Use Nix only for what a plain file can't express.
- `dotfiles/` is split by platform, each mirroring `$HOME`: `common/` for every machine, `linux/` and `darwin/` for one platform only. Every file under `<dir>/.config` is linked automatically by `users/common.nix`; files outside `.config` are linked in `users/common.nix`, `users/linux.nix` or `users/darwin.nix`.
