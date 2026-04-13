# Translation Workspace Baseline Design

## Goal

Freeze the current Skull Horde translation workspace in a local git repository so future translation work can safely iterate from a known working baseline.

## Current Context

- `repo/skull_horde` contains the full reverse-engineering workspace.
- The workspace includes tools, proto definitions, decompiled Lua, test code, font build project, backups, dumps, and multiple rebuilt archive variants.
- The user explicitly wants to keep everything, including temporary artifacts and failed attempts, not only curated sources.
- The currently working direction is the English-slot Russian patch path, with the active Steam install updated from rebuilt archive files.

## Chosen Approach

Initialize a git repository directly in `repo/skull_horde`, document the workspace, and commit the entire current tree.

## Why This Approach

- It preserves every artifact needed to retrace prior experiments.
- It gives an immediate rollback point without additional reorganization work.
- It keeps future translation changes auditable even if the repo is noisy.

## Scope

The baseline capture should include:

- all current files in `repo/skull_horde`
- documentation describing what the workspace contains
- instructions for rebuilding and deploying the current patch flow
- one initial commit representing the current baseline

## Documentation To Add

### README

The root `README.md` should explain:

- the purpose of the workspace
- where the Steam install lives
- what part of the current patch flow is known to work
- where key files live (`tools/`, `font_build/`, `work/`, `backups/`)

### Workflow Notes

`docs/WORKFLOW.md` should explain:

- how archive resources are discovered
- how `lang.lua` is edited and rebuilt into `.luac`
- how fonts are rebuilt with the exact Defold `bob.jar`
- how `game.arci`, `game.arcd`, and `game.dmanifest` are rebuilt and copied into the Steam folder
- how to restore backups

## Git Policy

- Create the repository locally in `repo/skull_horde`.
- Commit everything currently present, including generated and temporary artifacts, because preserving current context is the explicit requirement.
- Do not touch the game folder's own contents beyond the already-established patch deployment flow.

## Risks

- The repository will be large and noisy because generated artifacts are included.
- Future diffs may be harder to read unless later cleanup introduces structure.
- Some paths may contain machine-specific absolute references, but they are still useful for reproducing the current environment.

## Acceptance Criteria

This baseline capture is complete when:

1. `repo/skull_horde` is a git repository.
2. The current full workspace is committed.
3. `README.md` explains the workspace at a high level.
4. `docs/WORKFLOW.md` explains how to continue translation and deployment work from this point.
