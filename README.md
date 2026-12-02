> [!NOTE]
> This configuration uses Hyprland's Lua API and requires Hyprland v0.55 or newer.

# Atershell

A Hyprland and Quickshell desktop configuration for Arch Linux, with a dynamic island for app search, wallpaper selection, and system controls.


## Support

[![Ko-fi](https://img.shields.io/badge/Ko--fi-FF5E5B?style=for-the-badge&logo=ko-fi&logoColor=white&labelColor=101418)](https://ko-fi.com/samyns)
[![Buy Me a Coffee](https://img.shields.io/badge/Buy_Me_A_Coffee-FFDD00?style=for-the-badge&logo=buy-me-a-coffee&logoColor=black&labelColor=101418)](https://www.buymeacoffee.com/samyns)

A ⭐ on the repo or sharing your own rice in the issues makes me just as happy.


# SHOW OFF
https://github.com/user-attachments/assets/f3366b70-cfa0-46ef-b4f5-e461546364e2

## Quick install

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/lainx86/atershell/main/install.sh)
```
or
```
curl -fsSL https://raw.githubusercontent.com/lainx86/atershell/main/install.sh | bash
```

## What's included

- **Window manager**: Hyprland with custom keybinds (QWERTY layout)
- **Shell/widgets**: Quickshell with a custom lockscreen, audio visualizer, and companion.
- **Bar**: Atershell, adapted from [impasto](https://github.com/andreumassanet/impasto), provides the dynamic island, app launcher, wallpaper picker, and notifications. The old Waybar is not started.
- **Terminal**: Kitty
- **Theme**: NieR-inspired with custom video transitions

## Control Center

Press `SUPER + Tab` or click the island clock to open Controls. Press the
shortcut again or use `Esc` to close it.

- **Wi-Fi and Bluetooth**: open each tile for network selection or device pairing.
- **Audio**: change volume on the slider or expand it to choose an output.
- **Display**: choose Extend or Mirror when an external monitor is connected.
- **Quickshare**: send or receive files by QR code or link. The default is LAN;
  the optional internet tunnel uses `cloudflared`.
- **Notifications**: see history and use the Focus tile to toggle Do Not Disturb.

## Customization

The app launcher, wallpaper, display mode, Quickshare, and Always on helpers
live in `config/atershell/scripts/`. The installer keeps `qshare` as the
command-line name for Quickshare.

The Spotify player includes lyrics from [LRCLIB](https://lrclib.net). Track title,
artist, album, and duration are sent to LRCLIB once when the track changes.
Timed lyrics follow playback and seeking; plain lyrics can be scrolled manually.
Lyrics availability depends on LRCLIB and an internet connection.

Run the lyrics parser checks with `QT_QPA_PLATFORM=offscreen qmltestrunner -input tests/tst_Lyrics.qml`.

Personal overrides go in `~/.config/hypr/user.lua` - this file is **never** overwritten by updates.

Example:

```lua
hl.monitor({ output = "DP-1", mode = "2560x1440@144", position = "0x0", scale = 1 })
hl.config({ input = { kb_layout = "us" } })
hl.bind("SUPER + G", hl.dsp.exec_cmd("firefox"))
```

## Keybinds

| Key | Action |
|-----|--------|
| `SUPER` (tap) | Toggle app launcher in the Dynamic Island |
| `SUPER + L` | Lockscreen |
| `SUPER + T` | Terminal (kitty) |
| `SUPER + B` | Browser (Blanc; requires `blanc.desktop`) |
| `SUPER + E` | File manager (Thunar) |
| `SUPER + P` | Wallpaper picker in the Dynamic Island |
| `SUPER + Q` | Close window |
| `SUPER + F` | Fullscreen |
| `ALT + Tab` | Cycle windows |
| `SUPER + 1/2/3/...` | Switch workspace |
| `SUPER + ALT + 1/2/3/...` | Move window to workspace |
| `SUPER + Page Up/Down` | Cycle workspaces |
| `SUPER + ALT + Page Up/Down` | Move window to adjacent workspace |
| `Print` | Screenshot |
| `ALT SHIFT + S` | Region screenshot |

## Credits

Inspired by [caelestia-dots/shell](https://github.com/caelestia-dots/shell).

Inspired by https://github.com/flickowoa/dotfiles.git 
## License

The original [Unit-3](https://github.com/samyns/Unit-3) configuration is MIT. The [Atershell bar and island](config/atershell/UPSTREAM.md), adapted from impasto, are GPL-3.0.
EOF

## Star History

<a href="https://www.star-history.com/?repos=lainx86%2Fatershell&type=date&legend=top-left">
 <picture>
   <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/chart?repos=lainx86/atershell&type=date&theme=dark&legend=top-left" />
   <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/chart?repos=lainx86/atershell&type=date&legend=top-left" />
   <img alt="Atershell star history" src="https://api.star-history.com/chart?repos=lainx86/atershell&type=date&legend=top-left" />
 </picture>
</a>
