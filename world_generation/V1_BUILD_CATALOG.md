# OriginFall V1 build catalog and housing appearance

## Authority, art and archive boundaries

The new virtual-square independent session appends 35 verified visual housing variants after the exact existing 118 construction definitions. The 153 active blueprints include 50 housing choices (15 existing + 35 appended), 151 imported building visuals and two procedural paths. The road has an existing illustration; its playable surface is procedurally surveyed. The footpath uses the established procedural symbol. No new primary models were created.

- `game/data/v1_core_manifest.json`: active, canonical visual/definition/archetype IDs, measured geometry, conservative reserved plots, origin metadata, era and style.
- `game/data/v1_variant_definitions.json`: complete append-only authoritative records and 7 checked source GLB pack approvals. Each variant shares its exact existing housing archetype's capacity, resources, stages, labor, maintenance, site constraints and unlocks. Only identity/name, visual pack, measured geometry, conservative plot and source/presentation metadata vary. Style biome labels are presentation context, not invented terrain bonuses.
- `game/scripts/v1_variant_catalog.gd`: enforces same archetype mechanics and conservative measured plot envelope; rejects duplicates, malformed pack approvals and changed costs before configuring the construction owner.
- `game/scripts/building_view_source.gd` / `building_presenter.gd`: project approved actual mesh-node names under the selected variant definition ID. The owner retains this same ID through placement and save/load. A selected variant is never painted with its parent's model.
- `game/ui/build_catalog.gd`: V1 mode is explicit on the new virtual map. Only the intersection of the active manifest and exact authorized definitions enters the horizontal virtualized strip. The existing planner/dispatcher remains authoritative. Locked cards cannot retain a stale plan. The older spherical mode retains its exact 118 definitions; its 2,162-card visual browser remains available in development/full stages. Compact-only Android stages can omit that cold gallery while retaining the 118 original playable cards.

## Compact preview atlases

`tools/build_v1_card_atlases.py` copies only existing authored render cells, preserves alpha/aspect ratio, rejects missing or duplicate visible cards and writes three lossless 1,024 × 1,024 WebP pages using 128 × 128 cells. The generated `v1_build_card_index.json` binds each active ID to an exact source cell, source and page hashes, and the exact roster digest. Its counts distinguish 151 authored building renders, one procedural-road reference image and one procedural path symbol. The original 33 art sheets and every Blender/GLB source remain unmodified.

Regenerate when the V1 manifest changes, with the original source sheets available:

```sh
python world_generation/tools/build_v1_card_atlases.py
python world_generation/tools/build_v1_card_atlases.py --verify-only
```

The tool requires Python Pillow with WebP support (verified Pillow 13.0.0 locally; it is developer tooling, not an Android dependency). Staging must verify exact committed generated page hashes and include the index/pages. Runtime loads only visible tile atlas references; closing or moving the strip removes off-screen controls and image ownership. The previous source art consumed 5,405,776 bytes; the three new pages total 1,851,892 bytes, a 65.742% reduction. These are file sizes, not device VRAM measurements.

## Safe non-destructive appearance exchange

Projects → choose a completed operational V1 house → **Housing appearance** → select a verified card → **Apply housing appearance**.

The action only exchanges geometry between real visual variants of the same canonical archetype with identical mechanics and exactly the same reserved plot dimensions. It revalidates current terrain, vegetation, technologies, era, occupation (excluding only the same building), historical construction record, and every original consumed stage/repair receipt. It refuses incomplete/repairing/damaged, alternative-material-plan, changed foundation, unsuitable, enlarged or different-archetype sites.

The instance identity, location, orientation, condition, status, workers, completed labor, maintenance history, plot, capacity, spent materials and stock remain exact. No resource transfer is made. This is **appearance only**, not a physical reconstruction, tier/capacity upgrade or salvage system. Physical demolition/redevelopment with partial material refunds needs a distinct, validated work/salvage ledger and explicit refund policy; it is not implemented or simulated by this action.

## Verification

Godot 4.8 headless host, fresh imported real assets:
- `verify_v1_build_catalog.gd` — 852 checks, zero failures on full stage; 970 checks, zero failures after a fresh compact-only import with old art sheets and gallery index deliberately omitted from an isolated test stage. Includes 153 actual cards, 50 Homes, all 35 actual variant R0 meshes and conservative containment, era lock/refusal, touch swipes and 48-pixel actions at 640×320 / 960×540 / 1600×720, selected-ID placement, finite stage materials, paired save/reload and legacy art availability.
- `verify_housing_redevelopment.gd` — 56 checks, zero failures. Includes spent material and repair receipt checks, forbidden/incomplete/expanded/disallowed site cases, actual Projects action and renderer mesh exchange under the same instance ID, exact stock/record reversion, no refund/double credit, paired save, forged session unlock refusal.
- The Android runtime probe and smoke checks now require the actual 153/50/2 V1 card counts, no cold gallery, bounded visible tiles and the locked dirt-road illustration. Actual ARM phone/Android execution not established by these host checks.
