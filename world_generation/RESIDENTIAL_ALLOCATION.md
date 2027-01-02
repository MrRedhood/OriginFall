# Industrial Residential Allocation

**Scope:** Optional, individually reviewed residential housing parcels. This is not a general automatic zoning system, RCI economy, traffic simulation, or the old Plan mode.

## Player workflow

1. In a town using automatic named construction, progress naturally to Industrial era, research Organized Construction → Advanced Construction Methods → Construction Mechanization → **Residential Allocation**. Appropriate Classical Housing research remains necessary for the home itself.
2. Center the camera on a clear, dry location directly adjoining an actual completed maintained road. Open the settlement menu → **Residential parcels**. This action is not available before the research and settlement requirements.
3. Select Fired-Brick Cottage (5 actual beds) or Plastered Stone House (6 actual beds), rotate in 90° steps, and tap **Review at map center**. The exact parcel is the snapped footprint of the chosen real house, not an arbitrary rectangular district. Review shows the footprint, positive road frontage, capacity, ordinary bill and missing materials, crew-hours and real need. Names are player-readable; canonical IDs remain internal.
4. Tap **Enable parcel** after reviewing. Generation waits for a later completed game day, positive real resident bed shortage after outstanding housing commitments, and available local bill materials. It uses the same ordinary paid placement authority and no conditional-site override. A maximum of one generated construction can be pending at a time. If the home cannot be safely requested the parcel waits; no stock, residents, crew or building are granted for enabling.
5. Actual delivery, named construction shifts, paid stages, wear, repair and occupancy belong to the existing construction and survival owners. Use normal Direct Build for any other building or conventional placement. Use the parcel panel to disable future allocation without demolition; use ordinary Projects cancellation if the already generated construction should be cancelled. An ordinary cancellation immediately disables its parcel so it is not recreated automatically.
6. Three checks prevent runaway allocation: actual operational bed count, committed capacity of all local incomplete/nonoperational repairing housing, and one generated pending project globally. Family splits and unborn children are not counted as arbitrary extra bed demand. Housing remains inside the existing 2 km settlement shelter radius.
7. Initial limit: **16 historical parcels per town**, each can request one home only. This bounded first version preserves all paid site and cancellation provenance in saves. It does not repaint/purge historical parcel evidence to reset the cap.

## Owner and persistence

city_residential_allocation.gd stores the optional parcel owner, exact world seed, explicit enable state, serial, completed evaluation day, footprint, orientation and associated actual construction identity. It calls independent_session.command(place) only after the actual construction site's assessment, maintained road frontage, cultivation clearance and local supply checks pass. The normal construction record stores the parcel association; normal accepted research, material and labor receipt validation are unchanged. A completed home may undergo a supported same-mechanics appearance change without deleting the original parcel witness.

The optional top-level owner is saved only when a parcel exists. Historical saves without it restore empty; the legacy city zoning annotation view schema remains unchanged. Restore checks world/shape/range/chronology, actual research purchase, building/site linkage, exact tile normalization, serial uniqueness, and rejects all orphan tagged records. Future allocation rechecks road/site conditions; a previously valid home does not lose its paid status if the road later becomes unavailable. The owner is not part of a camera/UI view state.

At the authoritative settled day boundary, evaluation is bounded to the 16 entries and one ordinary construction request. No work occurs on every rendered frame or with no entries. A slow or interrupted source/production day cannot authorize a premature plan. Session advancement and the actual world loop re-use the same last-evaluated-day guard.

## Evidence and limitations

- The regression verify_residential_allocation_session.gd uses explicit controlled flat terrain and finite QA material/earned-point credits; the 140-day Industrial milestone, 24 paid ordinary housing constructions, real road and 30 actual original citizens, actual demand from ordinary demolition, normal research payments, delivery/labor/stage receipts and full save/restore are all genuine owners. It is not a claim of a naturally researched physical Android playthrough.
- Full owner+HUD test includes actual mouse input into production HUD controls at compact 640×320 and wide 1600×720, exact 48px targets, locked menu, off-road invalid quote, stale duplicate, explicit enable, insufficient material wait, one generated paid 1,100 crew-hour cottage, disable, ordinary cancel/no respawn, and malformed save rejection/round-trip.
- The separate prior Plan annotation registry stays historical/internal. No commercial/industrial/office zone growth, mixed-density development, traffic routing, land value, wage/tax system, free buildings, or speculative household demand has been added.
- Physical Android frame rate, thermal, cutouts and touch verification remain separate device testing.

Run developer regression:

    godot --headless --path world_generation --script res://game/tests/verify_residential_allocation_session.gd
