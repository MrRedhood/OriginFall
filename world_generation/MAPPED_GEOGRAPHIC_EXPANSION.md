# Experimental local mapped chart expansion

The native mapped fixed and generated modes can explicitly enlarge an existing
9.6×9.6 km (3×3 native chunks) chart to a bounded 16×16 km (5×5 chart) once. This
is not whole-planet simulation. The full independently generated OriginFall
sphere remains the source for actual sampled terrain and visual relief; native
OriginAI remains the sole owner of citizens, inventories, settlement state,
time, weather, work, stock, capacity and resource transactions.

The Terrain drawer contains **Expand to 16 km** (only
when the source is bound, the native day is complete, and the matching native
library advertises schema 2). Its worker regenerates the exact previous source
and checks its identity; samples the 16 outer chunks at the actual geodesic
cell centres (16,384 new samples); and prepares the 81×81 visual relief,
surface colors and woodland eligibility masks. Existing nine checked raw
receipt records are preserved exactly. Cancellation leaves the native source
unchanged. The native engine validates the parent source hash, identity,
classifications and complete sorted chart, then atomically expands the same
native world. Unknown, mixed and unsupported classes remain blocked; there is
no mapping to fabricated freshwater, physical deposits, vegetation stocks or
passability. Homogeneous native river/lake classes remain impassable. Shapes
and woodland silhouettes remain decorative rather than collectible objects.

The expanded local camera is bounded to native cells -64…95; the map shows
actual checked class tiles and unknown context. Camera rebasing, streamed mesh
budgets and existing native movement/settlement/production remain unchanged.
Elevation remains presentation-only (200m samples with native 100m cell
centres). No new native slope or subcell crossing semantics. No physical-device
performance claim.

Default expanded saves are separate from v1:
- Fixed: user://native_geographic_local_v2.
- Seeded: user://native_geographic_seeded_v2/seed_<signed_seed>.
The existing immutable source manifest filename is retained inside each
separate directory; schema 2 records exact prior digest, source identity,
mode/selection revision and expanded digest. The original checkpoint is
not replaced. Use **Load 16 km** in the file controls explicitly (choosing
the same seed in generated mode); actual source sampling is repeated before
native restore. Ordinary mapped Load remains v1. A v2 checkpoint requires a
capable native decoder. A failed or mismatched source verification refuses
the candidate.

Actual fixture reproduction (host Godot, no native stock or state created):
```sh
ORIGINFALL_EXPANSION_FIXTURE_DIR=/absolute/existing/output/directory \
  godot --headless --path world_generation \
  --script tools/export_native_local_expansion_fixture.gd
```
The fixture uses the actual approved seed-42891 anchor and a separate actual
shoreline anchor. The latter has five mixed freshwater/dry blocked outer
chunks with 2,293 freshwater centres. Its source is an engine test fixture,
not a new standalone scenario.
