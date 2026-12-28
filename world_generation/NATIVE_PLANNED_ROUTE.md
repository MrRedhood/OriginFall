# Native selected resident queued route (optional)

The Residents drawer contains **Show selected resident’s planned route** and
**View planned destination**. The toggle is initially off. This view is available
only when the pinned OriginAI header/library supports
`originai_v20_planned_route_v1`. Older compatible ABI20 libraries still provide
the existing public destination in the resident profile; the route control
reports unavailable, draws no path, and never computes a substitute.

The displayed route consists solely of the native engine's existing local
queue, up to 96 cardinal cells from the current authoritative position to its
current local destination. Its length is the size of the queued 100 m cells,
not a time or physical walking-speed estimate. It may change due to autonomy,
health, weather, scarcity, replanning or arrival. It is **not occupied movement
history** and does not expand distant migration legs. Dashed amber overlays
and their destination symbol are presentation only, not roads, collisions,
resource objects, newly traversable terrain or a second pathfinder.

The bridge validates the actor, completed day, runtime world key, current cell,
bounded adjacent queue, destination and mapped-source coverage before
installing a presentation receipt. One request is made for a changed selected
ID/completed state hash; disabled, pending, stale and modal-map states never
query. Only segments on actual loaded native terrain in the nearby camera
region are rendered. Dash and destination vertices sample the existing immutable
visual relief height plus 0.65 m (flat in ordinary native mode); this never
changes native terrain cost or cell positions. Each edge contributes at most three two-triangle dashes,
plus a two-triangle destination diamond (maximum 578 triangles). Geometry
rebuilds only when discrete camera/source/route inputs change; rebases use the
same native 100 m units. The camera button focuses the checked current planned
destination without moving a citizen or altering simulation state.

The existing citizen animation and actual completed-day position markers are
unchanged. In particular, future queued nodes are never replayed as past walking
positions. Save/load persists the authoritative native queue through its native
checkpoint only; the route overlay is rebuilt read-only for the fresh runtime
key.

## Verified host evidence

- Actual canonical Om voluntarily accepted a 20-cell route from (0,0) to
  (-20,0). Native completed day 1 moved him to (-11,0), leaving nine queued
  cells. The plan view correctly withheld pending/stale paths and never drew
  already consumed cells as future travel. State hash across reads, camera
  navigation, and save/load: `ff2f1640fefb4a3d918b45fae778f6beb1a5fdbdb399b798283d184d5bdd826d`.
- `character_qa/verify_native_planned_route.gd`: 86 checks, zero failures;
  full visible 20-edge overlay 122 triangles, actual rebasing, unchanged
  presentation cache, map/selection/pending/restore and hash checks.
- `character_qa/verify_native_mapped_route.gd`: 72 checks, zero failures;
  actual approved spherical source, voluntary three-cell route, all 60 dash/
  destination vertices conform to actual nonflat relief, no query or movement
  outside the mapped source.
- Actual earlier ABI20 header/library without the additive symbol: graceful
  unsupported receipt, public destination still works, no mesh and no leak.

These are host verification results and triangle/receipt budgets, not measured
physical Android FPS or runtime performance.
