# Skull Horde Translation Workspace

This repository is the local reverse-engineering and translation workspace for the Steam build of Skull Horde.

## Paths

- Workspace root: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde`
- Steam game install: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/SteamLibrary/steamapps/common/Skull Horde`

## Directory Overview

- `tools/`: custom Defold archive, manifest, font, GUI, and Lua inspection/rebuild helpers
- `proto/`: protobuf definitions used to decode Defold resources
- `font_build/`: exact-Defold rebuild project used to generate compatible fonts and `.luac` files
- `work/`: extracted artifacts, decompiled Lua, patched resources, and rebuilt archive variants
- `backups/`: copied original game archives for rollback
- `docs/`: plans and workflow notes
- `test/`: Node tests for custom tooling

## Current Working Direction

The current patch flow works by keeping the game on the existing English language slot and replacing selected English strings with Russian text in `lang.luac`, while also rebuilding the font path for Cyrillic support.

The Steam install is patched by rebuilding and replacing these three files:

- `game.arci`
- `game.arcd`
- `game.dmanifest`

## Important Notes

- The game stores resources inside Defold archives, not as loose files.
- Some GUI text is static in `.guic`, but other text is set at runtime from `.luac` and `.gui_scriptc` modules.
- Patching `settings.gui_scriptc` directly has proven risky; the stable path so far is to work through `lang.luac` and exact-version rebuilt assets.
