# New-game map creator

The primary **Start New** opens the settlement setup, rather than loading a world immediately. Pick a signed nonzero integer seed (or Random), opening difficulty, climate and a starting landscape. Generate a preview, then choose an area on the world map or retain the suggested area. The sticky **Start settlement** button is only enabled when the preview contains a legal matching site. In the actual world, the player still confirms the camp marker; no preview creates a save, claims land, spawns citizens, or grants supplies. Existing saves and explicit secondary **Quick start** remain separate.

## Actual authority and limits

- The existing virtual terrain generator determines both maps, land/water, biome and climate. No alternate generator or fake overlay. Starting landscape chooses a location within this world, not a different global terrain distribution.
- 1,500 × 1,500 km coordinate bounds; 22,500 addressable 10 km regions; runtime active 3D window remains 12 × 12 km.
- Whole-world 72 × 72 survey and local 112 × 112 survey of the proposed 12 km area; these are bounded overview rasters, not part of the active 3D scene. At overview scale a region is smaller than one raster pixel; the touch coordinate maps to the canonical region grid (coarse touch precision depends on the display). The local map marks the actual proposed point.
- Six landscape options: balanced, freshwater (within actual 150 m of freshwater), forest, grassland, highland, dryland. Every suggested point must satisfy the real camp slope/water/clearance validator. The selected regional survey never falls back silently to a different region. A limited survey can find no matching legal site; select another region or preference.
- Existing mild/temperate/harsh climate and four real opening-supply difficulties are used. The summary reads the same Camp policy as the live game. All setups retain the canonical 30 survivors (10 male/20 female). No arbitrary new disaster toggle or altered world size is advertised.
- Worker samples the CPU terrain owner on one cancellable thread and returns bounded images/site data. GPU texture creation and UI updates occur on the main thread. The exact seed is serialized in the transient payload as a string, with integer coordinates and a canonical region check. The async startup controller captures those values before load; the world revalidates the proposed site before positioning its camp marker. Restore never consumes this transient request.

## Verification

`tests/verify_world_setup_preview.gd` uses actual terrain, compact 640 × 320 screen pointer events, an actual controller and independent camp confirmation to check all six preferences, reproducibility, region and seed validation, menu launch gating, existing-saves behaviour and canonical starting stock. `game/tests/verify_map_setup_live.gd` exercises the real virtual world scene and async startup rather than the stub. Both are registered with independent regression markers. Physical Android frame timing and touch behaviour are not certified by these host tests.
