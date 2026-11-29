#!/usr/bin/env bash
# Disney Epic Mickey 2 — 60 FPS Fix: put the original game files back (30 FPS).
# Same options as install.sh (--game-dir DIR, --yes).
exec "$(dirname "${BASH_SOURCE[0]}")/install.sh" --restore "$@"
