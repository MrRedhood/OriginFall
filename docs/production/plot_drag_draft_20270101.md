# Interrupt-safe drag-to-size plot placement (2027-01-01)

Verified exact local current candidate 3c301f2, Godot 4.8. This is a
presentation-only fix; no construction/economy/terrain authority,
resource costs, research or asset data changes.

Actual reproduction on the unmodified current runtime:
a real wide landscape pasture drag was released at a resized footprint,
then rotated 90°. Starting another physical terrain drag and interrupting
it with a second finger reset the prior unconfirmed draft to minimum.
VIRTUAL_GAME_ENTRY_QA 213 checks, exactly one failure (the lost prior
dimensions, center and rotation). This is a practical Android gesture
interruption defect, not a construction transaction or stock loss.

The placement panel now captures a read-only copy of the previous
unconfirmed draft before beginning a new resize. If interrupted by a
second finger, focus/pause, canceled/invalid release, or invalid initial
tile rectangle, the prior exact dimensions, center, anchor and cardinal
rotation are restored. The old site consent is not restored: the existing
quote is invalidated and the draft is reassessed against current owner
state. A failed initial rectangle does not capture the scene pointer.
A successful release keeps the actual new size, and the original explicit
reset still returns to the owner minimum.

The compact active review now shows changing dimensions with concise
min/max-edge feedback and exposes exact per-side bounds in its existing
detail/summary, while the Plan action remains disabled during a drag.
Only the already-existing owner rules apply: ordinary/specialized farms
1–200 per side (including 1×200), pasture/barn 10–200, dry storage yard
2–50, fixed starter market 7×6 (not draggable). No changes to actual
stage materials or recipe entitlement.

## Final verification

* VIRTUAL_GAME_ENTRY_QA **258/258**, actual seeded 30-founder game and
  current 2,365 construction cards. Actual wide second-finger interruption
  and 640×320 compact focus interruption now preserve exact prior rotated
  draft, clear capture and retain complete production/construction snapshots.
  Actual panel tests standard and specialized farms, pasture, barn and yard:
  min-size feedback, independent rectangular axis clamp, max-size feedback,
  exact owner material bills at maximum, no placement authorization while
  dragging, valid release and canceled subsequent resize. Fixed market
  rejects resizing and preserves 7×6. Actual owner stage bills and entire
  stock/construction snapshots unchanged by browsing.
* CITY_CONSTRUCTION_TILES_QA **40/40**, preserved exact owner grid bounds,
  max 40,000-cell single sparse building record, finite paid barn and
  mixed-size field mesh geometry, and exact saved dimensions.
* Final total **298 assertions, zero failures**, host actual-world and
  physical-coordinate input regression only; not physical Android
  certification. One intermediate test fixture omitted re-entering
  Review mode after selecting each blueprint, causing a presentation
  dictionary access error; corrected the fixture, final complete suite
  green, no errors suppressed.

No source assets or archives deleted. No gameplay mechanisms newly claimed.
