# Workflow

This document describes the currently verified patch workflow. The Russian README is the main entry point: [../README.md](../README.md).

## Current Safe Patch Set

The verified patch replaces only these Defold resources:

- `/utilities/lang/lang.luac`
- `/utilities/fonts/body.fontc`
- `/_generated_Stoke-Regular_48719c63ab6e0cd1.glyph_bankc`

Do not add `settings.luac`, `.guic`, or `.gui_scriptc` resources to the default replacement map unless a separate Steam launch test confirms the change. Mixing those resources across game/Defold builds has caused startup failures.

## Local Game Files

The game stores resources inside Defold archives. Contributors must provide these files from their own Steam install:

- `game.arci`
- `game.arcd`
- `game.dmanifest`
- `game.projectc`

Keep a local backup before patching:

```bash
export GAME="$HOME/.steam/debian-installation/steamapps/common/Skull Horde"
mkdir -p backups/steam-build-23607100
cp "$GAME/game.arci" "$GAME/game.arcd" "$GAME/game.dmanifest" "$GAME/game.projectc" backups/steam-build-23607100/
sha1sum backups/steam-build-23607100/game.* > backups/steam-build-23607100/SHA1SUMS
```

`backups/` is ignored by git.

## When Steam Updates The Game

Treat every new Steam build as a new baseline. Do not copy old patched archives onto a new game build.

Required steps:

1. Let Steam update or verify the game.
2. Confirm the clean game launches before patching.
3. Back up the clean `game.arci`, `game.arcd`, `game.dmanifest`, and `game.projectc`.
4. Rebuild the patch from that clean backup.
5. Keep the replacement map minimal.
6. Launch the patched game through Steam.
7. Update `README.md` and this file with the verified Steam build, backup folder name, and any changed replacement resources.

If the patched game crashes on a new build, restore the clean backup or run Steam integrity verification before trying another patch. Do not keep rebuilding from already-patched or mismatched archives.

## Dependencies

Install Node dependencies:

```bash
npm install
npm test
```

Download Defold bob locally. These files are intentionally ignored by git:

```bash
mkdir -p tools
curl -L -o tools/bob-c648578.jar "https://d.defold.com/archive/beta/c648578eec5200898ae81cf17ef6430e1af1a37f/bob/bob.jar"
curl -L -o tools/bob-96510847.jar "https://d.defold.com/archive/beta/96510847a863f52a7f75084e0ea7a934ca60899a/bob/bob.jar"
```

Known bob versions:

- `bob-c648578.jar`: Defold `1.12.2`, SHA `c648578eec5200898ae81cf17ef6430e1af1a37f`
- `bob-96510847.jar`: Defold `1.12.4`, SHA `96510847a863f52a7f75084e0ea7a934ca60899a`

Use a local Java runtime compatible with bob.

## Edit Translation

Edit:

```text
work/utilities.lang.lang.decompiled.lua
```

The patch currently writes Russian text into the `en` language slot. This is intentional: it keeps the runtime language path stable.

Then sync the source into the Defold rebuild project:

```bash
cp work/utilities.lang.lang.decompiled.lua font_build/utilities/lang/lang.lua
```

## Rebuild Defold Outputs

Build the legacy font glyph bank and the refreshed language module:

```bash
cd font_build
java -jar ../tools/bob-c648578.jar --root . --output build-c648 build
java -jar ../tools/bob-96510847.jar --root . --output build-96510847-refresh build
cd ..
```

Expected generated files:

- `font_build/build-c648/_generated_NotoSans-Regular_cbde6246ea5995e4.glyph_bankc`
- `font_build/build-96510847-refresh/utilities/lang/lang.luac`

The tracked `work/patched-body-c648.fontc` points the original game body font resource at the original Stoke glyph-bank URL. The replacement map then replaces that Stoke glyph bank with the generated Noto Sans glyph bank.

## Rebuild Archives

Use the clean game files from backup:

```bash
node tools/rebuild-defold-archive.js \
  backups/steam-build-23607100/game.arci \
  backups/steam-build-23607100/game.arcd \
  backups/steam-build-23607100/game.dmanifest \
  work/replacements/archive-replacements.json \
  work/patched-archive-local
```

This produces:

- `work/patched-archive-local/game.arci`
- `work/patched-archive-local/game.arcd`
- `work/patched-archive-local/game.dmanifest`

`work/patched-archive-*` is ignored by git.

## Deploy And Validate

Copy only the rebuilt archive triplet into the Steam install:

```bash
cp work/patched-archive-local/game.arci \
   work/patched-archive-local/game.arcd \
   work/patched-archive-local/game.dmanifest \
   "$GAME/"
```

Validation must be manual through Steam:

1. Launch the game through Steam.
2. Confirm it reaches the main menu.
3. Confirm Cyrillic renders correctly.
4. Check menu/settings text.
5. Check a few unit/item descriptions and intro text.

Only commit a workflow/build-map change after the launch test passes.

## Windows Notes

See [WINDOWS_AGENT_HANDOFF.md](WINDOWS_AGENT_HANDOFF.md) for the Windows workflow.

Windows release builds should be rebuilt and verified on Windows. Linux-built archives are useful for development, but past testing showed that Windows can fail differently. Always back up the clean Windows game files before patching.

## Useful Tools

- `tools/search-archive.js`: search archive entries for strings
- `tools/dump-entry.js`: dump a specific archive entry
- `tools/inspect-guic.js`: inspect GUI scene resources
- `tools/inspect-font-map.js`: inspect `fontc`
- `tools/inspect-glyph-bank.js`: inspect `glyph_bankc`
- `tools/inspect-lua-module.js`: inspect `.luac`, `.scriptc`, `.gui_scriptc`
- `tools/rebuild-defold-archive.js`: rebuild archive triplet with replacements
