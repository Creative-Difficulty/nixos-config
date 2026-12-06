# Claude remarks

Notes from sessions with Claude Code about decisions that aren't obvious from the config itself.

## Hyprland: hardware cursors (`WLR_NO_HARDWARE_CURSORS`)

*2026-10-19*

- The `WLR_NO_HARDWARE_CURSORS` env var (formerly the `hyprland.wlr_no_hardware_cursors` option in `modules/hyprland.nix`) was removed. Hyprland dropped wlroots for its own backend, aquamarine, in v0.42.0 and no longer reads any `WLR_*` variable.
  - Verified locally: the string `WLR_` appears 0 times in the installed Hyprland 0.56.2 binary and in libaquamarine 0.15.0. Supported vars such as `HYPRLAND_NO_RT` and `AQ_NO_MODIFIERS` are present.
- The replacement is the Hyprland option `cursor:no_hardware_cursors`:
  - `0`: use hardware cursors if possible
  - `1`: never use hardware cursors (what the old env var meant)
  - `2`: auto, which disables them when tearing (**default**)
- **It is intentionally not set** in `dotfiles/linux/.config/hypr/hyprland.lua`. The old env var was already ignored, so the system has been running on the default `2` all along, and the cursor works fine on nouveau. Setting `1` would change behavior: software cursor, slightly more overhead and possible lag.
- **When to set it:** if the cursor becomes invisible or glitchy, e.g. after switching to the proprietary NVIDIA driver, set `no_hardware_cursors = 1` in the `cursor` section of `hyprland.lua`.

Sources:
- [Hyprland v0.42.0 release notes](https://github.com/hyprwm/Hyprland/releases/tag/v0.42.0): "Wlroots has been dropped, and is no longer a dependency of Hyprland."
- [Hyprland Wiki: Variables](https://wiki.hypr.land/Configuring/Basics/Variables/), section `cursor`, `no_hardware_cursors`
- [Hyprland Wiki: Environment variables](https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/) (only `HYPR*` / `AQ_*` are listed)

## Shells: Home Manager generates the rc files on purpose

*2026-12-06*

- `dotfiles/common/.claude/CLAUDE.md` says to use `programs.<prog>` "never to generate a config file". Shells are the deliberate exception: `programs.bash` (Linux) and `programs.zsh` (macOS) generate `.bashrc`, `.profile`, `.bash_profile`, `.zshrc`, `.zshenv` and `.zprofile`.
- **Why:** other modules hook into the shell, and none of these hooks can be a package wrapper, because they change the running shell (its directory, environment or functions):
  - session variables: sourcing `hm-session-vars.sh`, which only exists with Home Manager
  - completions: the Nix profile's completion folders on zsh's `fpath`
  - direnv: `direnv hook`, from `enable*Integration` in `users/programs/direnv/direnv.nix`
  - yazi: the `yy` cd-on-exit function, from Home Manager's `programs.yazi` (turned on in `users/programs/yazi/yazi.nix`)
  - Ghostty: its shell integration (Ghostty would also inject it by itself)
- **My own part is still a real file:** `dotfiles/linux/.bashrc` (read through `bashrcExtra`) and `dotfiles/darwin/.zshrc` (read through `initContent`).
- **Rejected alternative:** linking the rc files as plain dotfiles and writing these hooks into them by hand. That breaks the CLAUDE.md rule that shell glue for one tool never goes into `dotfiles/.bashrc`. The files still wouldn't work without Nix, and the direnv and yazi modules' shell options would stop doing anything.
- The CLAUDE.md rule itself was left unchanged.

Sources:
- [Home Manager options](https://nix-community.github.io/home-manager/options.xhtml): `programs.bash.bashrcExtra`, `programs.zsh.initContent`, `home.shell.enableShellIntegration`
