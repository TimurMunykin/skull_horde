# Skull Horde Unofficial Russian Translation

This repository is a community workspace for maintaining an unofficial Russian translation patch for Skull Horde.

The Russian README is the canonical entry point: [../README.md](../README.md).

## What This Repository Contains

- Translation source: `work/utilities.lang.lang.decompiled.lua`
- Defold rebuild project: `font_build/`
- Custom archive tools: `tools/*.js`
- Defold protobuf definitions: `proto/`
- Replacement maps: `work/replacements/*.json`
- Tests for the custom archive tooling: `test/`

## What This Repository Does Not Contain

This repository must not distribute Skull Horde game archives or generated patch archives:

- `game.arci`
- `game.arcd`
- `game.dmanifest`
- `game.projectc`
- `backups/`
- `work/patched-archive-*`
- `font_build/build-*`
- Defold `bob.jar` files
- local JDK/JRE folders

Each contributor builds from their own legitimate Steam copy of the game.

## Verified Baseline

Currently verified Steam build:

- Skull Horde build: `23607100`
- Verified on Linux through Steam

Current safe replacement set:

- `/utilities/lang/lang.luac`
- `/utilities/fonts/body.fontc`
- `/_generated_Stoke-Regular_48719c63ab6e0cd1.glyph_bankc`

Do not add `settings.luac`, `.guic`, or `.gui_scriptc` to the default replacement map without a separate Steam launch test.

## Build Summary

Install Node dependencies:

```bash
npm install
npm test
```

Set your game path:

```bash
export GAME="$HOME/.steam/debian-installation/steamapps/common/Skull Horde"
```

Back up clean Steam files:

```bash
mkdir -p backups/steam-build-23607100
cp "$GAME/game.arci" "$GAME/game.arcd" "$GAME/game.dmanifest" "$GAME/game.projectc" backups/steam-build-23607100/
```

Download local Defold bob jars:

```bash
mkdir -p tools
curl -L -o tools/bob-c648578.jar "https://d.defold.com/archive/beta/c648578eec5200898ae81cf17ef6430e1af1a37f/bob/bob.jar"
curl -L -o tools/bob-96510847.jar "https://d.defold.com/archive/beta/96510847a863f52a7f75084e0ea7a934ca60899a/bob/bob.jar"
```

Build Defold outputs:

```bash
cp work/utilities.lang.lang.decompiled.lua font_build/utilities/lang/lang.lua

cd font_build
java -jar ../tools/bob-c648578.jar --root . --output build-c648 build
java -jar ../tools/bob-96510847.jar --root . --output build-96510847-refresh build
cd ..
```

Rebuild archive files:

```bash
node tools/rebuild-defold-archive.js \
  backups/steam-build-23607100/game.arci \
  backups/steam-build-23607100/game.arcd \
  backups/steam-build-23607100/game.dmanifest \
  work/replacements/archive-replacements.json \
  work/patched-archive-local
```

Deploy:

```bash
cp work/patched-archive-local/game.arci \
   work/patched-archive-local/game.arcd \
   work/patched-archive-local/game.dmanifest \
   "$GAME/"
```

Launch through Steam and validate manually.

## AI Agent Context

If an AI coding agent is working in this repository:

- Main translation file: `work/utilities.lang.lang.decompiled.lua`
- Current safe patch map: `work/replacements/archive-replacements.json`
- Never commit game archives, backups, Defold build outputs, bob jars, local JDKs, or release zips.
- Keep the patch minimal.
- Do not modify `settings.luac`, `.guic`, or `.gui_scriptc` by default.
- After a build change, ask the human maintainer to launch the game through Steam before committing.

See [WORKFLOW.md](WORKFLOW.md) for the longer workflow.
