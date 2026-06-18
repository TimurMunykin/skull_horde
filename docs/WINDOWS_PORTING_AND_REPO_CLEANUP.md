# Windows Handoff

Historical note: this file predates the confirmed Windows pass for game version `1.006` / Defold `1.12.4`. Use [WINDOWS_AGENT_HANDOFF.md](WINDOWS_AGENT_HANDOFF.md) for the current Windows workflow and verification status.

## Current State

- The workspace is already cleaned for GitHub. Cleanup is done.
- The Linux patch path works and was verified in the Steam build.
- A Windows-specific patch session is still needed because at least one Windows report said the rebuilt archive patch did not launch.
- The current repository history was rewritten to remove large generated artifacts, so old commit hashes mentioned in earlier notes are no longer reliable references.

## What This Repo Is For

This repository contains the source workspace used to build the Russian patch for Skull Horde.

Use it to:

- inspect Defold archive resources
- edit translated text in `lang.lua`
- rebuild `lang.luac`
- rebuild `game.arci`, `game.arcd`, and `game.dmanifest`

Do not expect this repo to contain the final release archives in git history. Generated artifacts were intentionally removed.

## Stable Translation Path

The currently stable path is:

1. Edit `work/utilities.lang.lang.decompiled.lua`
2. Copy it into `font_build/utilities/lang/lang.lua`
3. Rebuild exact `lang.luac` using the known-good Defold `bob.jar`
4. Rebuild the Defold archives using `tools/rebuild-defold-archive.js`
5. Copy the rebuilt `game.arci`, `game.arcd`, and `game.dmanifest` into the Steam game folder

## Important Constraint

Avoid patching `settings.gui_scriptc` directly unless absolutely necessary.

That path previously caused startup failure. The safe path so far is to work mainly through `lang.luac` and only touch other resources when there is clear evidence they are required.

## Patched Game Files

The patch replaces only these files in the game install:

- `game.arci`
- `game.arcd`
- `game.dmanifest`

## Important Files

Main text source:

- `work/utilities.lang.lang.decompiled.lua`

Archive rebuild mapping:

- `work/replacements/archive-replacements.json`

Main tools:

- `tools/defold-archive.js`
- `tools/defold-manifest.js`
- `tools/defold-hash.js`
- `tools/defold-crypto.js`
- `tools/rebuild-defold-archive.js`
- `tools/inspect-lua-module.js`
- `tools/search-archive.js`
- `tools/dump-entry.js`

Build project:

- `font_build/`

Useful docs:

- `README.md`
- `docs/WORKFLOW.md`

## What A New Windows Session Should Do

1. Confirm the Windows game version matches the version used when the Linux patch was built.
2. Verify that only these files are being replaced:
   - `game.arci`
   - `game.arcd`
   - `game.dmanifest`
3. Compare Windows behavior with these checkpoints:
   - original files
   - patch with only `lang.luac` changes
   - patch with broader archive changes
4. Narrow down whether Windows failure comes from:
   - archive rebuild structure
   - `dmanifest` fields
   - a specific rebuilt resource
5. Produce a Windows-compatible patch without broadening the resource changes unnecessarily.

## Suggested Prompt For A New Windows Session

```text
Need to fix the Skull Horde Russian patch for Windows.

Context:
- Game uses Defold archives
- Linux patch works
- Windows compatibility is not confirmed
- Only these files are replaced in the game install:
  game.arci
  game.arcd
  game.dmanifest
- Main translation source is:
  work/utilities.lang.lang.decompiled.lua
- Stable rebuild path is:
  lang.lua -> lang.luac -> rebuild archives
- Avoid patching settings.gui_scriptc directly unless necessary

Tasks:
1. Find why the rebuilt patch does not launch on Windows
2. Compare original vs patched archives on Windows
3. Isolate whether the problem is in dmanifest, archive rebuild, or one rebuilt resource
4. Produce a Windows-compatible patch
5. Keep the patch minimal
```

## Distribution Note

If distributing publicly, state clearly:

- Verified on Linux
- Windows compatibility not yet confirmed
- Game updates may invalidate the patch
