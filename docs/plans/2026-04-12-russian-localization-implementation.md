# Skull Horde Russian Localization Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Add a minimal working Russian localization path to the shipped Skull Horde Defold build, verify Cyrillic rendering, and change `RESET SAVE` to `СБРОСИТЬ СОХРАНЕНИЕ` in the live game install.

**Architecture:** Extract the packed Defold archive into the working directory, locate the menu text and font resources, add or force a Russian language path, and deploy only the modified files back into the original game folder after backing up originals. Prefer resource-level edits over blind binary replacement so the first milestone can grow into a fuller localization later.

**Tech Stack:** Defold packed desktop build (`game.arcd`, `game.arci`, `game.dmanifest`, `game.projectc`), `arcdEx`, shell tools, manual resource patching.

---

### Task 1: Prepare Working Area And Safe Backup Paths

**Files:**
- Create: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work/`
- Create: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/backups/`
- Reference: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/SteamLibrary/steamapps/common/Skull Horde/`

**Step 1: Verify the source files exist**

Run: `ls "/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/SteamLibrary/steamapps/common/Skull Horde"`
Expected: `game.arcd`, `game.arci`, `game.dmanifest`, `game.projectc`, and the game executable are present.

**Step 2: Create working and backup directories**

Run: `mkdir -p "/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work" "/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/backups"`
Expected: directories are created with no errors.

**Step 3: Back up the core shipped archive files before any live edit**

Run: `cp "/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/SteamLibrary/steamapps/common/Skull Horde/game.arcd" "/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/backups/" && cp "/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/SteamLibrary/steamapps/common/Skull Horde/game.arci" "/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/backups/" && cp "/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/SteamLibrary/steamapps/common/Skull Horde/game.dmanifest" "/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/backups/" && cp "/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/SteamLibrary/steamapps/common/Skull Horde/game.projectc" "/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/backups/"`
Expected: backup copies exist in `backups/`.

### Task 2: Install Or Build Archive Extraction Tool

**Files:**
- Create: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/tools/`
- Create: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/tools/arcdEx/` or `arcdEx.full.jar`

**Step 1: Fetch the tool or its release artifact**

Run: use a non-interactive download path to place `arcdEx.full.jar` or the source tree in `tools/`.
Expected: a runnable extractor exists locally.

**Step 2: Verify it starts**

Run: `java -jar "/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/tools/arcdEx.full.jar" --help`
Expected: usage information is printed.

**Step 3: If no release jar is available, build from source**

Run: build the project with its documented Java dependencies and produce a runnable jar in `tools/`.
Expected: `java -jar ... --help` works.

### Task 3: Extract The Archive Into The Working Directory

**Files:**
- Create: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work/extract/`
- Reference: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/SteamLibrary/steamapps/common/Skull Horde/game.arcd`

**Step 1: List archive contents**

Run: `java -jar "/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/tools/arcdEx.full.jar" archive -l "/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/SteamLibrary/steamapps/common/Skull Horde/game.arcd"`
Expected: a list of internal Defold resource paths is printed.

**Step 2: Extract all files**

Run: `java -jar "/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/tools/arcdEx.full.jar" archive -v --outdir="/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work/extract" "/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/SteamLibrary/steamapps/common/Skull Horde/game.arcd"`
Expected: extracted files appear under `work/extract`.

**Step 3: Record extraction blockers if any files fail**

Run: inspect the extractor output and note any encrypted resources or failures in a short work log.
Expected: either full extraction or a known bounded list of failed resources.

### Task 4: Locate Menu Text And Language Resources

**Files:**
- Search in: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work/extract/**`

**Step 1: Search for target menu strings**

Run: search extracted files for `RESET SAVE`, `CONTINUE`, `SETTINGS`, `CREDITS`, `QUIT`, `NEW RUN`.
Expected: at least one matching resource path is identified.

**Step 2: Search for language-related structures**

Run: search extracted files for `default_language`, `lang`, `locale`, `i18n`, `ru`, `en`.
Expected: either a localization file structure is found or the lack of one is confirmed.

**Step 3: Search for menu GUI definitions and scripts**

Run: search for `*.gui*`, `*.script*`, `*.luac`, and any menu scene names near the located strings.
Expected: the files responsible for the main menu text are narrowed down.

### Task 5: Inspect The Main Menu Font Path And Glyph Coverage

**Files:**
- Search in: extracted `.font`, `.gui`, atlas, and texture-related resources

**Step 1: Identify the font resource used by the menu text**

Run: inspect the menu GUI resource and any linked materials or font files.
Expected: one or more exact font resources used by menu labels are identified.

**Step 2: Determine whether the current font already supports Cyrillic**

Run: inspect the font definition and its source font or glyph ranges.
Expected: either Cyrillic is already available or a missing-glyph problem is confirmed.

**Step 3: Choose the smallest viable font fix**

Run: decide between expanding the existing font glyph set or swapping to a compatible font with Cyrillic coverage.
Expected: one font edit path is selected with the least impact.

### Task 6: Add Minimal Russian Localization Path

**Files:**
- Modify: the located language resource or menu resource from Tasks 4 and 5
- Modify: any related config resource that controls active language

**Step 1: Create or extend Russian text entries**

Run: add `ru` entries for the smallest needed string set, starting with `RESET SAVE` -> `СБРОСИТЬ СОХРАНЕНИЕ`.
Expected: Russian text exists in the appropriate resource format.

**Step 2: Make Russian selectable or force Russian as active**

Run: wire the resource path into the existing language mechanism, or temporarily change the default active language to `ru`.
Expected: the game has a deterministic way to show Russian text.

**Step 3: If neighboring menu strings are in the same table, translate them too**

Run: add Russian for adjacent main menu labels only if they are trivial to include in the same patch.
Expected: optional extra menu translations without widening scope too much.

### Task 7: Patch Font Resources For Cyrillic Rendering

**Files:**
- Modify: located menu font resource(s)
- Possibly create: replacement font asset if required

**Step 1: Apply the minimal font resource change**

Run: update the font to include Cyrillic glyphs or replace its source with a Cyrillic-capable font.
Expected: menu font resource can render Russian letters.

**Step 2: Verify the translated string length still fits**

Run: inspect menu node settings and layout constraints in the GUI resource.
Expected: no obvious clipping risk remains, or a minimal width/scale/alignment tweak is identified.

**Step 3: Apply the smallest required layout tweak if the string is too wide**

Run: adjust only the specific menu node that needs more room.
Expected: `СБРОСИТЬ СОХРАНЕНИЕ` can fit visibly in the menu.

### Task 8: Rebuild Or Replace The Needed Packed Resources

**Files:**
- Modify: packed resource files in the live build, or a minimally rebuilt replacement set

**Step 1: Determine the lowest-risk deployment method**

Run: decide whether the game accepts loose extracted resources, requires repacked archives, or supports partial file replacement.
Expected: one concrete deployment path is selected.

**Step 2: Produce replacement artifacts from the edited resources**

Run: rebuild or patch the exact resource files needed for the live game.
Expected: a minimal set of deployable modified files is ready.

**Step 3: Keep untouched backups of every replaced original**

Run: confirm each replaced file has a backup in `repo/skull_horde/backups/`.
Expected: rollback is possible.

### Task 9: Deploy To The Original Game Folder And Verify Visually

**Files:**
- Modify: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/SteamLibrary/steamapps/common/Skull Horde/`

**Step 1: Copy only the modified live files into the original folder**

Run: replace the affected original files in the game install.
Expected: the original folder contains the localized resource patch.

**Step 2: Launch the game**

Run: start `SkullHorde.x86_64` from the game folder.
Expected: the game starts normally.

**Step 3: Verify the menu state**

Run: confirm visually that Russian is active and `RESET SAVE` now reads `СБРОСИТЬ СОХРАНЕНИЕ`.
Expected: Cyrillic renders correctly with no missing glyphs.

### Task 10: Document Exact Replacement Set And Rollback Procedure

**Files:**
- Create: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/docs/plans/2026-04-12-russian-localization-rollout-notes.md`

**Step 1: Record every modified file path**

Run: write down which extracted resources were changed and which live files were replaced.
Expected: reproducible deployment notes exist.

**Step 2: Record the rollback steps**

Run: document how to restore the original backed up files.
Expected: the patch can be safely undone.

**Step 3: Record open follow-up items for full localization**

Run: list remaining untranslated menu strings, missing language UI, and any unresolved font or layout issues.
Expected: the next iteration starts from a clean known state.
