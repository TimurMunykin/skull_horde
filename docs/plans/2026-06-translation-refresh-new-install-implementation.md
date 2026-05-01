# Translation Refresh For New Install Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Refresh the Russian patch against the newly installed version of Skull Horde at the new Steam path and rebuild the patch from the updated game resources.

**Architecture:** Treat the new game install as the fresh baseline, inspect and compare the updated Defold resources, merge the current Russian translation source onto the new language base, and then do one final exact-version rebuild and deployment.

**Tech Stack:** Defold archive inspection tools, exact `bob.jar`, decompiled `lang.lua`, custom archive rebuild scripts.

---

### Task 1: Inspect The New Install

**Files:**
- Reference: `/home/crazytimon/.steam/debian-installation/steamapps/common/Skull Horde/`

**Step 1: Verify new archive files exist**

Check the new install for `game.arci`, `game.arcd`, and `game.dmanifest`.

**Step 2: Inspect archive metadata**

Check archive version, entry count, and manifest resource count.

### Task 2: Extract Updated Language Resource

**Files:**
- Modify: working files under `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work/`

**Step 1: Locate the updated `lang.luac` entry in the new install**

**Step 2: Dump and decompile the updated `lang.luac`**

### Task 3: Merge Existing Russian Translation Onto New Base

**Files:**
- Modify: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work/utilities.lang.lang.decompiled.lua`

**Step 1: Compare the updated base against the current translated source**

**Step 2: Keep new keys or changed English text from the update**

**Step 3: Reapply Russian translation onto the refreshed base**

### Task 4: Rebuild Exact Language Module

**Files:**
- Modify: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/font_build/utilities/lang/lang.lua`
- Create: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/font_build/build-c648-refresh/`

**Step 1: Copy refreshed language source into `font_build`**

**Step 2: Rebuild exact `lang.luac` with the known-good `bob.jar`**

### Task 5: Rebuild And Deploy Updated Archives

**Files:**
- Modify: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work/replacements/archive-replacements.json`
- Create: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work/patched-archive-c648-refresh/`

**Step 1: Point replacements to the refreshed rebuilt `lang.luac`**

**Step 2: Rebuild `game.arci`, `game.arcd`, and `game.dmanifest` against the new install**

**Step 3: Copy the rebuilt archive files back into the new install path**

### Task 6: User Verification

**Files:**
- No repository file changes required

**Step 1: Ask the user to launch through Steam**

**Step 2: Have the user verify startup, menus, subtitles, and newly changed text**
