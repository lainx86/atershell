# Atershell upstream attribution

The Quickshell sources in this directory were copied from
[impasto](https://github.com/andreumassanet/impasto) at
`311b808afaef4f5eb729fbbd4df8ed7e1db77bdb`, copyright 2026 Andreu
Massanet. See [LICENSE](LICENSE).

Unit-3 uses a bar-only entry point. The grouped layout defaults to a 24 px
bar, a 4 px top margin and a notched island. Network and Bluetooth use icons
only, and the bell appears only when notifications are kept. Controls uses
a smaller default grid; the removed cards and shortcuts are still available
in the layout editor.
Unit-3 still owns its wallpaper, idle and lock handling, monitor layout, and
Hyprland settings.

Run Atershell with `qs -n -d -p "${XDG_CONFIG_HOME:-$HOME/.config}/atershell"`.

The default appearance uses Inter, JetBrainsMono Nerd Font Mono, and the
WhiteSur-dark icon theme. The installer lists these in the Arch/AUR packages.
