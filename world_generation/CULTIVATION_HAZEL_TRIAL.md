# Independent hazel cultivation trial

## Player workflow

In a newly generated revision-1 or revision-2 woodland world, tap an actual
wild hazel (`PLT-000027`) and collect its finite canonical raw `hazelnut`
stock. Move the camera centre to a suitable clear site. Open **Cultivate** and
plant one owned nut. The operation debits exactly one existing inventory unit
through a consumed receipt. The location is supplied by the actual preview
dispatcher, not by the UI payload. The plant's first crop matures after 730
simulated days, matching the existing species profile. Collect 18 canonical
hazelnut stock units in the following 365-day simulated harvest window by
approaching within 160 spherical metres. The first harvest is finite and
cannot be repeated or collected after expiry. Another trial requires another
actual owned seed.

No wild grain or cultivated crop seed is generated under this change. The
legacy reference flora revision lacks the wild hazel distribution; the panel
explains that limitation rather than gifting seed. Neolithic grain IDs/era
requirements remain unchanged.

## Ownership and scale

`game/scripts/cultivation.gd` owns at most 128 historical planting records and
24 active plots, 3m radius each, never whole-world grids. It checks exact
authored hazel habitat, stable dry suitable terrain, existing construction,
natural plant locations (including recoverable seed banks), and other
active plots. Construction commands reject overlapping active plots. No
catalog or render action grants stock.

Growth is an elapsed authoritative calendar rule pinned to the current
authored hazel profile (21-day germination, 730-day maturity, 18-unit edible
capacity), not wall-clock days. The documented first harvest is a deliberately
small horticulture trial, not the full crop/farm simulation. It does not model
water, soil depletion, pollination, periodic perennial harvest, labor, crop
disease, animal feeding, or dynamic growing-weather losses. The trial is
retired after first harvest or expiry; it cannot replenish free inventory.
No founder/civilization canon changes or OriginAI integration occur.

The local view uses the existing actual Blender `Wild_Fruits_Flora_003.glb`
named hazel R1 mesh after germination, with size derived from the real game-day
age. One mesh resource is reused across a maximum of 24 local active plots.
The plot label marks the site before germination or when its actual asset is
unavailable. Collected or expired trial projections are retired; labels or
meshes have no stock authority.

## Persistence

Stable IDs/chronology and consumed seed/harvest stock receipts are validated
against the production owner in the combined session restore. Cultivation
snapshot schema 1 is present only in the new combined outer schema, while
prior schema 3/4/5 saves continue to restore without implicit stock or plots.
The owner validates every recorded site and active footprint, seed-debit
amount/time, exact first-harvest credit/time, historical overlap, and rejection
of orphan cultivation receipts. Save/restore uses the existing checked,
atomic two-generation disk envelope. Never reuse plot IDs.

## Verification in isolated exact Core21 source overlay

Godot 4.8 stable Linux headless, no physical Android FPS/performance claim.

- `tests/verify_cultivation.gd`: 36 assertions passed, zero failures. Generated
  shared seeded world 1234567, revision 2; actual wild hazel source
  `PLANT:1234567:45429355:21792877`; actual canonical gather of 10 nuts;
  real preview command dispatcher and real panel button spend one; day 729
  refuses harvest; actual disk save/load; day 730 yields exactly 18; duplicate,
  remote actor, forged location, missing receipt, forged over-capacity credit
  and chronology all rejected. Second trial expiring on day 1825 does not
  credit additional stock. Pre-cultivation payload compatibility verified.
- `tests/verify_cultivation_projection.gd`: 9 assertions passed, zero failures.
  Existing exact GLB SHA-256
  `560617a0830facd1474e17d86d8f55e7074675f45a4cc5c3406b0677004a9626`.
  Godot imported the named R1 mesh, 210 triangles. Seed marker, juvenile mesh
  with scale .12, intermediate scale, mature scale 1.0, and harvested view
  retirement verified. No full rendered Android validation performed.
- Headless editor import with exact hazel pack: no parse/compile errors.

Additional baseline, cross-owner, full-scene and Android gate testing belongs
to the merged private-main candidate. The full agriculture system remains
outside this narrow first playable cultivation lane.
