
### Native citizen presentation reconciliation

A completed-day page reconciles existing marker and rig nodes by stable native
entity ID, exact imported actor recipe, appearance, LOD and world key, rather
than rebuilding the visible population every day. Co-located citizens retain
one marker with all visible IDs and one representative; the inspected close
view has one rig, Balanced/Detail at most eight, Performance at most four.
Only one immutable pack request can be outstanding; the existing bounded pack,
material and weak-reference triangle budgets remain authoritative. Camera
rebasing updates exact native cell transforms, and exiting the viewport or
changing session/appearance/tier releases the old nodes.

Consecutive verified completed-day receipts can establish a changed cell for
an individually identified resident. A retained animated actor at that cell
plays its checked authored walk clip once **in place**, followed by idle. This
does not reconstruct any subcell route, interpolate between daily snapshots,
or infer movement from a goal. A resident inspector caption identifies the
last observed motion and explicitly says no exact route is shown. Infant
resting and intentionally static distant variants retain their own authored
policy. Camera changes, checkpoint restoration and coalesced day gaps do not
replay motion. Opening the regional map stops skeletal playback and
instantiation; closing resumes the latest checked view without replay.
Rendering does not change native simulation state.

Actual Godot 4.8 host + canonical native ABI verification:
`godot --headless -s character_qa/verify_native_citizen_reuse.gd` passed
149/149 checks, including actual seed20261227 Om movement to (0,-11),
(0,-22), (0,-32), (0,-33), one retained rig and four authored walk cycles,
real checkpoint restoration with identical state hash, cross-chunk rebasing,
map-modal and accelerated-time reconciliation. Twenty identical-page
refreshes created zero actors, markers or pack requests; coalesced accelerated
refreshes created zero actors. Full test sequence (including intentional
selection, view departure, close tier and new-session changes) observed 8
builds, 46 reuses, 7 drops, 2 pack requests, maximum 2 live representatives
and no failed jobs. Additional test-only completed-page projections use
actual imported infant/static/close rigs and check view removal, appearance
replacement, four/eight quality limits, preserved exact markers and released
weak-ref budgets. These projections are not synthetic native gameplay or
evidence of biological events. No ObjectDB leaks or script errors in the
verbose run. Physical Android frame rate is not measured here.
