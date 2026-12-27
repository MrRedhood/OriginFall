# Bounded nearest local building presentation query

This corrects the existing local construction view rather than introducing
another index or simulation authority. The old BuildingViewSource first
allocated scalar dictionaries for every active building, calculated every
worldwide distance and sorted all in-range rows before retaining 48.
The construction system already owns a derived Cartesian sphere occupation
index maintained by successful placement, cancellation and validated restore.

## Exact bounded query

- OriginFallConstruction now exposes a local read-only scalar nearest query
  (radius 1–2,000 metres, maximum 48 rows), used by BuildingViewSource.
  The original full building_view_rows diagnostic copy remains supported.
- At the known PlanetWorld metric radius, Euclidean chord length never
  exceeds geodesic distance; an in-range center's Cartesian coordinate
  difference cannot exceed the 2,000m query radius. The existing 4,096m
  cell size conservatively covers such centers with the 27 neighboring
  cells, independent of date-line wrapping or polar longitude convergence.
- The actual existing distance_m computation still supplies the exact
  distance. Rows are selected by that distance and then stable string ID,
  retaining the original center-distance criterion and deterministic order.
  The test includes the actual largest catalog footprint and a valid
  synthetic 2,000×2,000m maximum-footprint definition. Neither a large
  footprint nor an LOD alters the current center-distance rule. A future
  footprint-intersection policy must be an explicit separate feature,
  not a silent rendering change.
- Only bounded nearest candidate IDs/distances are retained and only
  selected scalar rows are copied. Zero-cap requests perform no distance
  queries. Dense local buckets honestly evaluate each local center; this
  does not pretend that every possible local query is O(48).
- Non-spherical generic fixtures/providers retain exact full-scan distance
  behavior, but still project only the bounded selected rows.
- The owner epoch/identity validation remains unchanged; the generic
  BuildingPresenter.bind_source copy-only provider still requires no
  local authority methods. No new spatial index, state mutation,
  saved field, asset counts or OriginAI interaction.

## Actual measurements and evidence

Godot 4.8 host. Two fixtures used the real construction owner, actual
place/ID/occupation transactions, actual PlanetWorld sphere metric,
geodesic and local projection, and explicit synthetic suitable terrain.
There is no fabricated building-record dictionary, supplied free material
or attempt to bypass existing 1,024-record owner capacity. This is a
development preview benchmark, not a claim of native million-person
scalability or physical Android FPS.

### Dispersed + local edge fixture

1,024 accepted plans: 960 dispersed, 58 close local, 6 special date-line,
pole, exactly equal-distance ID ties, current largest footprint and
Cartesian cell-boundary cases. Across 96 old/full-copy vs indexed queries,
complete previously produced view dictionaries exactly match.

| Metric | Previous full-copy/scan | Indexed bounded projection |
|---|---:|---:|
| Exact distance calls (includes selected local projection) | 98,352 | 96 |
| Observed 96-query host elapsed µs | 301,405 | 3,683 |

### Fully local worst case

A separate owner held 1,024 genuinely accepted plans, all visible within
420m. The two methods produced exactly identical nearest-48 rows across
12 queries. Both evaluated 12,864 exact distances (honestly all visible
centers plus selected local projections); bounded row selection avoided
the full record copy/sort. Observed 12-query elapsed time was 84,728 µs
previous vs 29,720 µs indexed. These are measured cloud-host observations
and will vary; no real Android memory or FPS claim.

New test: **241/241 checks, zero failures**, including exact previous
snapshot equality, zero limit, stable equal-distance ID tie, maximum
footprint inside/outside original radius, dense cap, actual save/load
derived-index rebuild, canceled-center removal, generic nonmetric fallback,
independent scalar copy and unchanged authoritative snapshots.

Unchanged current regressions: 95-definition/30-pack actual building view
46/46, loader ticket 81/81, owner binding 53/53, existing construction
spatial index 1,136/1,136, orientation66/66, construction clarity32/32,
construction599/599. Save/recovery gates are documented in the accompanying
actual evidence logs.

Physical device performance remains unverified. The current local
independent manual preview capacity remains 1,024 total construction records;
native civilization-scale rendering must keep using bounded authoritative
projections and never require loading all buildings.

Actual save-recovery fixture 55/55 and actual recovery UI 11/11 also
passed. The timing comparison executed the exact prior full-copy,
distance/sort/limit algorithm and the indexed path in the same candidate
test process; it is not an Android benchmark or a comparison of
different host environments.
