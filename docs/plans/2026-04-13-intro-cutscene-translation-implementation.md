# Intro Cutscene Translation Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Translate the opening intro cutscene subtitle sequence into Russian and deploy it through the safe `lang.luac` patch path.

**Architecture:** Patch the `cutscene_trailer*` English strings inside the decompiled language module, rebuild the exact-version `lang.luac` from `font_build/`, then rebuild and redeploy the Defold archive files used by the Steam install.

**Tech Stack:** Defold `lang.luac`, exact `bob-c648578.jar`, custom archive rebuild tooling, Steam game archive files.

---

### Task 1: Update Intro Subtitle Strings

**Files:**
- Modify: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work/utilities.lang.lang.decompiled.lua`

**Step 1: Locate `cutscene_trailer*` entries**

Update only the intro trailer subtitle entries.

**Step 2: Replace English text with Russian**

Use a dramatic, literary tone.

### Task 2: Rebuild Exact Language Module

**Files:**
- Modify: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/font_build/utilities/lang/lang.lua`
- Create: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/font_build/build-c648-mods-intro/`

**Step 1: Copy patched Lua source into `font_build`**

**Step 2: Rebuild with exact `bob.jar`**

### Task 3: Rebuild And Deploy Archives

**Files:**
- Modify: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work/replacements/archive-replacements.json`
- Create: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/work/patched-archive-c648-intro/`

**Step 1: Point replacements to the new rebuilt `lang.luac`**

**Step 2: Rebuild archive files**

**Step 3: Copy rebuilt archive files to the Steam install**
