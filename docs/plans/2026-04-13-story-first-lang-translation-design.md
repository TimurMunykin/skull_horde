# Story-First Lang Translation Design

## Goal

Translate `lang.lua` in a story-first order so the game's narrative voice is established before broader UI and system translation work continues.

## Current Context

- The current stable patch path is based on editing the English slot inside `lang.luac`.
- Main menu text and intro trailer subtitles are already translated through this path.
- Direct intervention in some runtime GUI script resources can break startup, so the safe path is to keep using `lang.luac` whenever possible.
- The user wants narrative context and consistent style to lead translation decisions.

## Chosen Approach

Translate all `cutscene_*` entries first, grouped by story progression, then move to tutorial and non-story text later.

## Why This Approach

- It establishes a consistent narrator voice early.
- It improves later translation quality because terminology and tone become grounded in the plot.
- It stays inside the currently proven safe patch pipeline.

## Scope For The Next Phase

Translate these groups in order:

1. `cutscene_trailer*`
2. `cutscene_dungeon*`
3. `cutscene_sewer*`
4. `cutscene_cemetery*`
5. `cutscene_arena*`
6. `cutscene_cathedral*`

## Style Direction

- High, dramatic narrator voice
- Dark fantasy tone
- Distinct perspective of the necromancer protagonist
- Prefer natural Russian literary phrasing over literal syntax copying
- Keep key repeated motifs stable across scenes: flesh, bone, ascension, betrayal, order, undeath

## Workflow

For the full translation pass:

1. Edit the `en` strings in `work/utilities.lang.lang.decompiled.lua` block by block
2. Do not rebuild after each block
3. Rebuild exact `lang.luac` with the known-good Defold `bob.jar` once at the end
4. Rebuild and deploy archive files to the Steam install once at the end
5. Have the user verify in-game through Steam once the large pass is complete

## Risks

- Some scenes may need line-length adjustment for subtitle readability.
- A large single-pass translation may require later terminology cleanup for consistency.
- Context in isolated subtitle lines can still be ambiguous without in-game verification.

## Acceptance Criteria

This phase is successful when:

1. All `cutscene_*` strings are translated into Russian.
2. The game still launches with the stable `lang.luac` patch path.
3. The translated subtitle sets read as one coherent voice rather than isolated literal lines.
