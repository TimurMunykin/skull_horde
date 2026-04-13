# Intro Cutscene Translation Design

## Goal

Translate the opening intro cutscene subtitles into Russian using the already working English-slot patch path.

## Approach

Use the existing `lang.lua -> lang.luac -> rebuilt archive` workflow. Update only the `cutscene_trailer*` English subtitle entries, rebuild `lang.luac` with the exact Defold `bob.jar`, and deploy the rebuilt archive files to the Steam install.

## Why This Approach

- It reuses the only patch path already proven to launch safely.
- It avoids modifying risky runtime GUI script resources.
- It keeps the scope narrow to the specific intro subtitles the user wants next.

## Acceptance Criteria

1. The game still launches.
2. The opening intro subtitles display in Russian.
3. The translation keeps a dramatic, literary tone.
