# Story-First Lang Translation Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Translate all narrative `cutscene_*` entries in `lang.lua` into Russian while preserving the currently stable `lang.luac`-based patch path.

**Architecture:** Work directly in the decompiled language source, translate story blocks in progression order, rebuild exact `lang.luac` using the known-good Defold toolchain, then rebuild and redeploy the packed game archives for user validation through Steam.

**Tech Stack:** decompiled `lang.lua`, exact `bob-c648578.jar`, custom Defold archive rebuild tooling, Steam game archive files.

---

### Task 1: Translate Dungeon And Sewer Cutscenes

**Files:**
- Modify: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work/utilities.lang.lang.decompiled.lua`

**Step 1: Translate `cutscene_dungeon*`**

Use the established narrator tone from the intro trailer.

**Step 2: Translate `cutscene_sewer*`**

Keep terminology consistent with the dungeon scenes.

### Task 2: Translate Cemetery And Arena Cutscenes

**Files:**
- Modify: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work/utilities.lang.lang.decompiled.lua`

**Step 1: Translate `cutscene_cemetery*`**

Preserve the high dramatic voice and references to betrayal and ascension.

**Step 2: Translate `cutscene_arena*`**

Keep combat and spectacle language forceful and consistent.

### Task 3: Translate Cathedral Endgame Cutscenes

**Files:**
- Modify: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work/utilities.lang.lang.decompiled.lua`

**Step 1: Translate `cutscene_cathedral*`**

Maintain final-act intensity and stable key terminology.

**Step 2: Review all `cutscene_*` entries for consistency**

Normalize repeated phrases like ascension, flesh, bone, body, betrayal, and order.

### Task 4: Translate Remaining Non-Story Blocks

**Files:**
- Modify: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work/utilities.lang.lang.decompiled.lua`

**Step 1: Translate tutorial and onboarding text**

Translate tutorial, explanation, and onboarding strings in the same pass.

**Step 2: Translate UI and settings text that still remains in English**

Translate the remaining menu, settings, run state, and system-facing strings.

**Step 3: Translate descriptive gameplay text**

Translate item, effect, character, achievement, and related descriptive strings.

### Task 5: Rebuild Exact Language Module

**Files:**
- Modify: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/font_build/utilities/lang/lang.lua`
- Create: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/font_build/build-c648-cutscenes/`

**Step 1: Copy the updated decompiled language source into `font_build`**

**Step 2: Rebuild with exact `bob-c648578.jar`**

### Task 6: Rebuild And Deploy Archives

**Files:**
- Modify: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work/replacements/archive-replacements.json`
- Create: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work/patched-archive-c648-cutscenes/`

**Step 1: Point replacements to the rebuilt `lang.luac`**

**Step 2: Rebuild `game.arci`, `game.arcd`, and `game.dmanifest`**

**Step 3: Copy the rebuilt archive files into the Steam install**

### Task 7: User Verification

**Files:**
- No repository file changes required

**Step 1: Ask the user to launch through Steam**

**Step 2: Have the user verify the full translation pass in-game**

**Step 3: Capture any awkward lines for a polish pass**
