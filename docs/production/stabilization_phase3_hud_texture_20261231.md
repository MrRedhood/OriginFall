# Phase 3: stock rail cache and deterministic ETC2 reimport

## Stock rail

The city HUD previously copied the complete available stock inventory and recomputed its twelve category totals every 250 ms, even if the economy was unchanged. Key the read-only presentation snapshot by the actual production owner instance and its existing economy revision. Category detail keys additionally include the selected group and the include-zero toggle. Missing revision tokens retain the previous live polling behavior. A changed balance, newly restored/replaced owner, or category/filter change cannot return a stale view; the cache has no economy or inventory mutation capability.

Godot 4.8 Linux headless, actual virtual city and production owner containing all 2,581 catalog resource IDs (synthetic initial inventory, not player state): three fresh repetitions of 400 synchronous unchanged HUD refreshes, the same candidate code with revision provider disabled versus enabled. Median elapsed 1,166,571 µs → 3,164 µs (99.73% less CPU time for that deliberately unchanged refresh workload); authoritative inventory snapshots 400 → 1. This isolates avoidable polling work; it is not frame rate or physical RAM savings. One bounded UI projection is retained until the next real stock revision. On changing inventories the normal projection cost remains.

Three repetitions passed 25/25 assertions each, including exact group totals/captions, actual open Timber details, filter changes, real stock credit, and replaced production owner. Additional real virtual entry 188/188, HUD layout 751/751, economy overview 112/112, camera touch 54/54 passed. See machine-readable receipt in this directory.

## Deterministic reimport

After Phase 2 passed all six branch workflows, main retriggered those exact same sources. Main character run [52815770447](https://github.com/MrRedhood/OriginFall/actions/runs/52815770447) failed in the ration texture check: Godot reimported only the albedo and normal map; the generated roughness sidecar still had no ETC2 remap. This was not a citizen model budget failure. Rerunning only the failed main job on the same pre-fix commit passed (job 163494039425), confirming intermittent behavior rather than removing the failure condition.

Reproduced on the actual same three embedded ration images with Godot 4.8: edit importer options but retain the previous sidecar timestamp, then run a second import. The strict verifier rejects the missing actual ETC2 remap (exit 1). Fix only the generated stage .import sidecar writer to guarantee a distinct, increasing whole-second filesystem timestamp when options are written too quickly. Do not sleep for each image, alter the embedded/source GLB, delete assets, weaken remap verification, or accept theoretical compression. The isolated repaired project reimported all three images and verified 524,484 actual ETC2 bytes. Eight Python texture pipeline tests passed, including explicit same-second/clock-behind timestamp invalidation. Three fresh runs of the exact authored ration import/profile lane each passed all 63 checks and verified all three real ETC2 files (189/189 model/profile assertions total).

This is a fix for a real intermittent CI import issue, separate from the previously fixed logcat truncation. Full combined workflow verification remains required.
