# Skull Horde Russian Localization Design

## Goal

Add a minimal working Russian localization to the shipped Defold build of Skull Horde, verify Cyrillic rendering, and translate `RESET SAVE` to `СБРОСИТЬ СОХРАНЕНИЕ` as the first visible proof.

## Current Context

- The editable workspace `repo/skull_horde` is currently empty and will be used as a working area.
- The playable build is in `/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/SteamLibrary/steamapps/common/Skull Horde`.
- The game appears to be a packed Defold desktop build with `game.arcd`, `game.arci`, `game.dmanifest`, and `game.projectc`.
- `game.projectc` contains `default_language = en`, which suggests existing language support or at least a language config entry.
- Testing will be done directly in the original game folder after backups, not in a separate cloned install.

## Chosen Approach

Use a hybrid approach:

1. Extract the Defold archive into the working directory.
2. Identify where menu strings, language resources, and fonts are stored.
3. Add a minimal Russian language path rather than doing a blind binary text replacement.
4. Make the first visible target `RESET SAVE` -> `СБРОСИТЬ СОХРАНЕНИЕ`.
5. Verify Cyrillic rendering in the live game build by replacing files in the original folder after backing up the affected originals.

## Why This Approach

- A direct binary string patch is fragile and does not solve the separate-language requirement.
- A full translation is too large for the first milestone.
- A minimal `ru` path gives a clean foundation for later translation while keeping the first change small and testable.

## Scope Of First Milestone

The first milestone should achieve all of the following:

- Russian can be enabled, either through an existing language setting or temporarily by switching the default language to Russian.
- Cyrillic text renders correctly in the UI.
- `RESET SAVE` displays as `СБРОСИТЬ СОХРАНЕНИЕ`.
- If menu strings are stored together, nearby main menu strings may also be translated in the same pass.

## Technical Plan

### Archive Work

- Use `arcdEx` or an equivalent Defold archive extractor to list and unpack the archive contents.
- Work inside `repo/skull_horde` so extracted content and notes stay separate from the shipped build.
- Record which extracted files map back to the live build replacement strategy.

### String Discovery

- Search extracted files for `RESET SAVE` and the other main menu labels.
- Determine whether strings live in:
  - dedicated localization files,
  - GUI scene resources,
  - Lua bytecode or extracted Lua,
  - generated text resources.

### Font And Cyrillic Support

- Find the font resource used by the main menu.
- Determine whether the current font already contains Cyrillic glyphs.
- If not, replace it with or rebuild it from a font source that contains Cyrillic.
- Keep the visual style as close as practical to the original, but prioritize correct rendering first.

### Language Enablement

- Prefer using the game's existing language mechanism if present.
- If there is no accessible language selector in the shipped UI, temporarily force Russian through config or the relevant resource path for testing.
- Only add UI language selection if it is realistically achievable from extracted assets without excessive binary patching.

### Live Build Deployment

- Back up each original file before replacing it in the game folder.
- Copy only the minimal set of modified files into the original install.
- Launch the game from the original folder and verify the menu text visually.

## Risks

- Some extracted resources may be encrypted or partially opaque.
- Desktop `.luac` may not contain recoverable Lua source for all scripts.
- Repacking or partial replacement may require exact file layout or hashes.
- The translated string may not fit the existing menu width.
- Adding a real UI language toggle may be substantially harder than forcing `ru` as the active language.

## Acceptance Criteria

The first milestone is complete when:

1. The game still launches from the original Steam folder.
2. The main menu renders Cyrillic without missing glyphs.
3. `RESET SAVE` is shown as `СБРОСИТЬ СОХРАНЕНИЕ`.
4. The change is tied to a Russian language path rather than only a hardcoded English replacement, unless the archive structure makes that impossible.

## Out Of Scope For This Milestone

- Full translation of the entire game.
- Perfect typography matching the original font styling.
- A polished, user-facing language picker if the game does not already have one and adding one requires deep binary UI changes.
