# Workshop production presentation boundary (version 1)

The independent manual workshop remains the single local authority for stock,
escrow, production jobs, labor, station admission and elapsed game time.
This change is a player-display projection, not OriginAI integration. No
second inventory, simulation clock, job store, or native binding is added.
The previous production snapshots, save schema, and mutation API are intact.

## Why this boundary exists

The actual Build & craft panel used to deep-copy every historical job each
refresh solely to fill a 24-entry picker, and copied all stocked-resource
records just to show at most 30 names/quantities. The production ledger allows
50,000 jobs, including private reservation identifiers and other metadata.
The new view projects only the visible scalar fields from the same owner. The
job list retains at most 24 sorted IDs while scanning matching history,
avoiding both a full historical record copy and unbounded sort scratch.
Stock search reads only names and quantities; no full metadata copying.
Static catalog recipes and authoritative construction/station quotes remain
unchanged; only immutable recipe metadata is requested for selected details.

## Read-only protocol

`game/scripts/production_view_source.gd` wraps a weak reference to the
existing production owner. The owner provides three bounded projections.
The actual `construction_panel.gd` uses these snapshots, not the full inventory
or job snapshots. The existing `bind(authority, production, context, dispatch)`
continues to work unchanged; an optional fifth argument replaces only the
display provider.

| Query | Result (success envelope has `ok:true, version:1`) |
|---|---|
| `stock_snapshot(query, limit=30)` | `rows:[{id,name,units}],matches` |
| `jobs_snapshot(limit=24)` | `rows:[{id,recipe_id,status,elapsed_hours,labor_done,workers}],matches` |
| `job_snapshot(id)` | `row:{id,recipe_id,status,elapsed_hours,labor_done,workers}` |

* ID strings are canonical catalog resource IDs and actual stable job IDs.
* Stock is unreserved available inventory only. Search is case-insensitive
  substring by ID/name, trims whitespace, sorts ascending stable ID;
  the full matching count supports the existing additional-types notice.
* Job history is the existing `BUILDJOB-` namespace only, reverse
  lexicographic stable ID order (not claimed to be chronological).
  Detail can query exact historical IDs outside the latest 24 entries.
* Zero limits return exact counts, empty rows. Invalid/oversized requests,
  unknown detail IDs and expired owners return `ok:false`.
* Returned rows are new scalar dictionaries: no mutable state pointers,
  private receipts, reservations, or station ownership records. Invalid
  versions/shapes, duplicate IDs, malformed units and job statuses fail closed
  in the actual panel; no unsupported provider response enables cancellation.
* Commands still go through the existing dispatcher. Construction, quote,
  station admission and recipe requirements are revalidated by the owner.
  Display snapshots never grant or reserve stock and never progress elapsed
  time. The source must be rebound when the local owner is replaced.

## Future native-provider seam

A future authorized native provider may implement these three queries with the
same bounded scalar protocol and exact IDs. It must bind to the single
authoritative world/production source, provide coherent snapshots at safe
simulation boundaries, and replace the local owner rather than maintain
competing ledgers. Current work does not integrate OriginAI and does not
define native ABI functions. The player-facing panel can change layout freely
without changing production logic. The independent recipe catalog and
authoritative quote/command interfaces stay separate.

## Verification

Godot 4.8 headless, actual finite-escrow stress fixture, 10,000 successful
accepted/cancelled workshop jobs plus one more workshop job and one
non-workshop job (10,002 total). Actual previous full job dictionary:
3,160,612 JSON bytes; bounded 24-row projection: 2,876 bytes. Seven historical
copy/sort calls 184,004 µs versus seven bounded projection calls 22,963 µs
on the cloud host in one observed run. This is a display-read comparison,
not simulation throughput, runtime allocation/heap or physical Android FPS.

`game/tests/verify_production_view_boundary.gd`: 310 checks, zero failures,
including exact prior ordering/fields, private metadata exclusion, search,
caps/counts, malformed provider rejection, strong actual panel label and job
selection checks, alternate provider, weak owner expiry and exact
unchanged authoritative snapshot/conservation. Existing production exhaustive
461 authored recipes and legacy additive compatibility also verified.

Additional unchanged regression gates: construction 599/599, cardinal
orientation 66/66, actual local water service 141/141, actual rainwater UI
19/19, actual save-recovery UI 11/11; zero failures in each.

### Direct resource reference from actual available stock
The Build & craft card exposes a bounded stock dropdown derived from the same
validated 30-row projection. Selecting a real canonical resource and pressing
"View selected stock in guide" opens its exact static resource entry, including
its verified icon when available, source/use and actual catalog recipes.
Unknown or malformed provider resources fail closed; a reference is not a
stock grant, reservation or recipe enqueue. No per-item texture grid is held:
the guide loads only the selected icon through the existing two-atlas cache.
Actual 312/312 production-boundary checks and 32/32 real independent scene
checks passed; the scene exercised actual harvested Maple stock, exact resource
guide jump and unchanged inventory before/after.
