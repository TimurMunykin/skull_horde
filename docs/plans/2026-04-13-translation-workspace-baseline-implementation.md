# Translation Workspace Baseline Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Initialize `repo/skull_horde` as a local git repository, document the current translation workflow, and capture the entire current workspace in a baseline commit.

**Architecture:** Treat the existing reverse-engineering workspace as the source of truth and preserve it as-is. Add only thin documentation at the repo root and under `docs/`, then create a first commit containing every current file so future translation work can branch from a known checkpoint.

**Tech Stack:** local git repository, Markdown documentation, existing Node/Defold tooling already present in `repo/skull_horde`.

---

### Task 1: Add Workspace Overview Documentation

**Files:**
- Create: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/README.md`

**Step 1: Write the workspace purpose and structure**

Include:
- what `repo/skull_horde` is for
- where the Steam install lives
- which directories hold tools, backups, build inputs, and generated outputs

**Step 2: Note the current known-good patch state**

Document that the current path translates menu strings by patching the English slot and rebuilding archive files.

**Step 3: Save the README**

Expected: a new root `README.md` exists.

### Task 2: Add Workflow Documentation

**Files:**
- Create: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/docs/WORKFLOW.md`

**Step 1: Document the archive analysis workflow**

Include the main helper scripts used to inspect archives, manifests, fonts, GUI resources, and Lua modules.

**Step 2: Document the rebuild workflow**

Include the exact roles of:
- `font_build/`
- exact `bob.jar`
- rebuilt `.luac`
- `tools/rebuild-defold-archive.js`

**Step 3: Document deployment and rollback**

Include where the Steam files live and where the backups are stored.

### Task 3: Initialize Local Git Repository

**Files:**
- Create: `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/.git/`

**Step 1: Initialize git in the workspace root**

Run: `git init`
Expected: `.git/` is created.

**Step 2: Verify current status includes the full workspace**

Run: `git status --short`
Expected: the workspace contents appear as untracked files.

### Task 4: Create Baseline Commit

**Files:**
- Modify: full repository index and commit history

**Step 1: Stage the entire workspace**

Run: `git add .`
Expected: all current files are staged.

**Step 2: Create the initial baseline commit**

Run: `git commit -m "chore: capture skull horde translation workspace baseline"`
Expected: a first commit exists with the full current tree.

**Step 3: Verify the baseline state**

Run: `git status --short` and `git log --oneline -1`
Expected: working tree is clean and the new baseline commit is the current HEAD.
