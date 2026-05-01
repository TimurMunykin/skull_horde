# Translation Refresh For New Install Design

## Goal

Refresh the Russian translation patch against the newly installed version of Skull Horde from the new Steam library location.

## Current Context

- The previous patch workflow and translation source already exist in `repo/skull_horde`.
- The earlier game path is no longer the active install.
- The new active game path is:
  - `/home/crazytimon/.steam/debian-installation/steamapps/common/Skull Horde`
- The translation should be refreshed against this new install rather than blindly reusing old rebuilt archive outputs.

## Chosen Approach

Use the new game install as the source of truth, inspect the updated Defold archives, compare the new version of `lang.luac` against the existing translation source, and then reapply the Russian translation to the refreshed base before doing one final rebuild.

## Why This Approach

- It is safer after a game update.
- It catches newly added or changed text keys.
- It reduces the risk of shipping stale archive structure or stale resources from the previous install.

## Workflow

1. Inspect the updated `game.arci`, `game.arcd`, and `game.dmanifest` from the new install.
2. Verify archive version and resource counts.
3. Extract or decode the updated `lang.luac`.
4. Compare the new language base against the current translated `work/utilities.lang.lang.decompiled.lua`.
5. Merge the Russian translation onto the updated base.
6. Rebuild exact `lang.luac`.
7. Rebuild and deploy updated archive files to the new game install.

## Acceptance Criteria

1. The patch is rebuilt against the new install path.
2. The game still launches from the new install.
3. Existing Russian translation is preserved where still relevant.
4. New or changed text from the update is incorporated into the patched base.
