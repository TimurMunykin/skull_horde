# Workflow

## 1. Inspect Existing Game Resources

Useful helpers:

- `tools/search-archive.js`: search archive entries for strings
- `tools/dump-entry.js`: dump a specific archive entry
- `tools/inspect-guic.js`: inspect GUI scene resources
- `tools/inspect-font-map.js`: inspect `fontc`
- `tools/inspect-glyph-bank.js`: inspect `glyph_bankc`
- `tools/inspect-lua-module.js`: inspect `.luac`, `.scriptc`, `.gui_scriptc`

Key game files live in the Steam folder:

- `game.arci`
- `game.arcd`
- `game.dmanifest`
- `game.projectc`

## 2. Patch Translation Data

Current working translation path:

1. Dump and decompile the relevant Lua modules into `work/`
2. Edit `work/utilities.lang.lang.decompiled.lua`
3. Keep runtime language on `en` unless a dedicated language slot is proven safe
4. Replace English text entries with Russian text for the target UI strings

Related settings logic currently lives in:

- `work/utilities.settings.settings.decompiled.lua`

## 3. Rebuild Defold-Compatible Assets

Exact SDK build tools matter.

- Exact `bob.jar` used for the game version: `tools/bob-c648578.jar`
- Exact Java runtime used with bob: `tools/jdk-25.0.2+10-jre/`

Rebuild project:

- `font_build/`

This project is used for:

- rebuilding `.luac` modules from edited Lua source
- rebuilding `fontc` and `glyph_bankc` compatible with the game's Defold version

## 4. Rebuild Game Archives

The custom rebuilder is:

- `tools/rebuild-defold-archive.js`

Replacement mapping file:

- `work/replacements/archive-replacements.json`

This script produces rebuilt copies of:

- `game.arci`
- `game.arcd`
- `game.dmanifest`

## 5. Deploy To Steam Install

Copy rebuilt archive files into:

- `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/SteamLibrary/steamapps/common/Skull Horde`

Do not expect loose resources like `settings.guic` to appear in the Steam folder. They remain packed inside the Defold archive files.

## 6. Roll Back

Backups are stored in:

- `backups/`

Current update-era backup set:

- `backups/update-2026-04-12/`

To roll back, restore the archived originals for:

- `game.arci`
- `game.arcd`
- `game.dmanifest`

## 7. Validation Pattern

Preferred test loop:

1. Rebuild patched archives in `work/`
2. Copy them to the Steam folder
3. User launches the game through Steam
4. Validate target UI screens with screenshots

The user requested that game launch testing be done manually through Steam, not by running the executable directly from this workspace.
