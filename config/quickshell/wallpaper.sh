#!/usr/bin/env bash
exec qs -p "${XDG_CONFIG_HOME:-$HOME/.config}/atershell" ipc call island toggle wallpaper
