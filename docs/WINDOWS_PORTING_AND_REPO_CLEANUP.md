# Windows Porting And Repo Cleanup

## Current State

- Linux patch path works.
- The current broad Russian patch was verified on Linux.
- Windows users reported startup failure when replacing the patched archive files.
- Current working Linux commit:
  - `4a278d8` `feat: complete broad russian language pass`

## Patched Game Files

The current patch replaces only these files in the Steam game install:

- `game.arci`
- `game.arcd`
- `game.dmanifest`

These are Defold resource archive files and are expected to be cross-platform in principle, but the current rebuilt output still needs Windows-specific validation.

## What A New Windows Debug Session Should Do

Use this as the starting task list for the next session on Windows:

1. Confirm the exact game version on Windows matches the version used for the Linux patch.
2. Verify that only these three files are being replaced:
   - `game.arci`
   - `game.arcd`
   - `game.dmanifest`
3. Test whether the failure is caused by:
   - rebuilt `game.dmanifest`
   - rebuilt archive ordering/hash data
   - a specific patched resource inside the archive
4. Compare Windows behavior against these checkpoints:
   - original files
   - Linux-working patch with only `lang.luac` changes
   - minimal archive replacement subsets
5. Narrow down whether Windows fails on:
   - archive structure
   - manifest identity/signature fields
   - one particular rebuilt resource
6. Produce a Windows-compatible patch without changing unrelated resources.

## Suggested Prompt For A New Windows Session

```text
Need to fix the Skull Horde Russian patch for Windows.

Context:
- Game uses Defold archives
- Linux patch works, Windows patch does not launch
- Only these files are replaced:
  game.arci
  game.arcd
  game.dmanifest
- Workspace with tools is in repo/skull_horde
- Last known Linux-working commit:
  4a278d8 feat: complete broad russian language pass

Tasks:
1. Find why the rebuilt patch fails on Windows
2. Compare original vs patched archives on Windows
3. Isolate whether the problem is in dmanifest, archive rebuild, or a specific resource
4. Produce a Windows-compatible patch
5. Keep the patch minimal and avoid touching risky resources unless necessary
```

## Existing Useful Files In This Repo

- `tools/defold-archive.js`
- `tools/defold-manifest.js`
- `tools/defold-hash.js`
- `tools/defold-crypto.js`
- `tools/rebuild-defold-archive.js`
- `tools/inspect-lua-module.js`
- `font_build/`
- `work/utilities.lang.lang.decompiled.lua`
- `work/replacements/archive-replacements.json`

## Repo Cleanup For GitHub

The repository is currently too heavy for GitHub because it contains generated archives, dumps, builds, backups, and release artifacts.

### Keep In Git

- `README.md`
- `docs/`
- `tools/`
- `proto/`
- `test/`
- `package.json`
- `package-lock.json`
- `font_build/` source files only
- `work/utilities.lang.lang.decompiled.lua`
- `work/replacements/archive-replacements.json`
- other small hand-written source files needed to rebuild patches

### Remove From Git

- `font_build/build-*`
- `work/patched-archive-*`
- `backups/`
- dumped binary files in `work/`
- temporary decompilation outputs
- screenshots like `*.png`
- release zips
- large copied Steam artifacts

## Recommended .gitignore Targets

When preparing the repo for GitHub, ignore at least:

```gitignore
font_build/build-*/
work/patched-archive-*/
backups/
*.png
*.zip
work/*.bin
work/*.class
work/*.bytecode.bin
work/*.bytecode32.bin
work/*.bytecode64.bin
work/*.script.lua
work/cfr/
tools/jdk-*/
tools/*.tar.gz
tools/*.zip
tools/*.jar
```

## Cleanup Plan

Before publishing to GitHub:

1. Add `.gitignore`
2. Remove generated artifacts from the repo index
3. Keep only source inputs and rebuild tools
4. Keep one short document explaining how to rebuild the patch locally
5. Publish release artifacts separately instead of storing them in git

## Release Note

If distributing publicly right now, state clearly:

- Verified on Linux
- Windows compatibility not yet confirmed
- Replacing game archives may stop working after game updates
