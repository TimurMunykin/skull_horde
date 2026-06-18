# Windows Agent Handoff

## Purpose

This document is for the next agent/session that will run on Windows.

The Linux workspace is good for translation editing, archive inspection, and merge work after updates. However, past testing showed that a patch rebuilt on Linux could still fail on Windows, so public Windows patches should be rebuilt and verified on Windows.

Current status: one Windows pass is confirmed for game version `1.006` / Defold `1.12.4` with SHA `96510847a863f52a7f75084e0ea7a934ca60899a`. The latest Linux-checked Steam build in this workspace is `23607100`; if the target Windows install differs from the confirmed version, treat it as unverified until it launches on Windows.

## Current Important Commits

- `0722b66` `fix: support windows-compatible defold patch rebuild`
- `0dc3cff` `feat: refresh translation for updated game version`
- `6c18282` `docs: add windows agent handoff`

Use the latest `master` as the base.

## Confirmed Windows Result

This Windows pass succeeded for the updated game version.

Confirmed working game version data:

- game version: `1.006`
- Defold SDK: `1.12.4`
- sha: `96510847a863f52a7f75084e0ea7a934ca60899a`

Confirmed working Windows patch flow:

1. Build `lang.luac` on Windows with the exact bob:
   - `https://d.defold.com/archive/beta/96510847a863f52a7f75084e0ea7a934ca60899a/bob/bob.jar`
2. Rebuild the Defold archives on Windows using the current `tools/rebuild-defold-archive.js`
3. For readable Russian text on Windows, use the full language+font replacement set, not only `lang.luac`

Confirmed working Windows replacement map:

- `work/replacements/archive-replacements-lang-font-full-96510847.windows.json`

Lang-only test archive also exists for diagnostic use:

- `work/replacements/archive-replacements-lang-only-96510847.windows.json`

## What Is Already Done

- Russian translation source exists in:
  - `work/utilities.lang.lang.decompiled.lua`
- Archive replacement map exists in:
  - `work/replacements/archive-replacements.json`
- Tools for parsing and rebuilding Defold archives already exist.
- The translation was refreshed against the newer game install.
- A Windows rebuild for the refreshed version was verified to launch and display Russian correctly.

## What The Windows Agent Should Do

### 1. Prepare the Windows game path

Find the real Steam install path for Skull Horde on Windows.

You need these files from the game install:

- `game.arci`
- `game.arcd`
- `game.dmanifest`
- `game.projectc`

Back them up before testing.

If Steam has updated the game, first verify that the clean unpatched game launches. Do not reuse patched archives from Linux or from an older build as the Windows baseline.

### 2. Download the exact Defold bob.jar used by the current game version

The refreshed Linux pass detected this Defold SDK/build:

- `1.12.4`
- sha: `96510847a863f52a7f75084e0ea7a934ca60899a`

The bob URL that worked was:

```text
https://d.defold.com/archive/beta/96510847a863f52a7f75084e0ea7a934ca60899a/bob/bob.jar
```

### 3. Rebuild lang.luac on Windows

Copy:

- `work/utilities.lang.lang.decompiled.lua`

to:

- `font_build/utilities/lang/lang.lua`

Then run bob from `font_build/`:

```text
java -jar path\to\bob.jar --root . --output build-96510847-refresh build
```

This should produce:

- `font_build/build-96510847-refresh/utilities/lang/lang.luac`

### 4. Point the replacement map at the Windows-built lang.luac

Update:

- `work/replacements/archive-replacements.json`

so that `/utilities/lang/lang.luac` points at the Windows-built output.

### 5. Rebuild the Defold archives on Windows

Run:

```text
node tools/rebuild-defold-archive.js <game.arci> <game.arcd> <game.dmanifest> work/replacements/archive-replacements.json <output-dir>
```

This should produce rebuilt:

- `game.arci`
- `game.arcd`
- `game.dmanifest`

Important:

- The current custom rebuilder already contains the Windows compatibility fixes discovered in the previous session:
  - preserve the expected archive index ordering
  - preserve the original storage mode for replaced resources such as compressed+encrypted `.luac`
  - append replacement payloads safely into `game.arcd`

### 6. Replace the game files and test launch

Copy the rebuilt archive files into the Windows game folder.

Then test:

1. game launches
2. main menu text is Russian
3. intro subtitles are Russian
4. no black screen or startup crash

If Russian text appears as `~` or other placeholder glyphs, do not assume `lang.luac` is bad.
That symptom previously came from missing Cyrillic font/glyph-bank replacements, and the fix was to use the full Windows replacement set with:

- `body.fontc`
- `heading.fontc`
- `nonen_heading.fontc`
- the matching glyph banks

### 7. Only release a Windows patch after Windows verification

Linux rebuilds are good for development, but the public patch for Windows users should be rebuilt and verified on Windows.

## Important Constraints

- Avoid touching `settings.gui_scriptc` directly unless there is strong evidence it is necessary.
- The safe path so far is still centered on `lang.luac`.
- Keep the patch minimal: prefer language-layer changes over broad runtime resource edits.
- If support for a new Steam build is confirmed on Windows, update `README.md`, `docs/WORKFLOW.md`, and this file with the verified build and any changed steps.

## Primary Files To Read First

- `README.md`
- `docs/WORKFLOW.md`
- `docs/WINDOWS_PORTING_AND_REPO_CLEANUP.md`
- `work/utilities.lang.lang.decompiled.lua`
- `work/replacements/archive-replacements.json`
- `work/replacements/archive-replacements-lang-font-full-96510847.windows.json`

## Short Prompt For The Next Windows Session

```text
Need to produce a Windows-verified Russian patch for Skull Horde.

Use the current repo master.
Main translation source is work/utilities.lang.lang.decompiled.lua.
Rebuild the patch on Windows, not Linux.

Tasks:
1. Rebuild lang.luac with exact Defold bob 1.12.4 sha 96510847a863f52a7f75084e0ea7a934ca60899a
2. Rebuild game.arci/game.arcd/game.dmanifest on Windows
3. Replace only those archive files in the Windows install
4. Verify the game launches and the Russian text appears
5. Prepare the Windows release archive only after launch verification
```
