# Metric-sphere construction overlap broad phase
Reuse the actual existing Cartesian occupancy-bucket index for placement
assessment and save validation. The accepted geometry/spacing rule remains the
same conservative site half-diagonal circles plus 1m gap, not a new footprint
collision policy. Since each catalog site side is validated at <=2000m, two
maximal half-diagonals plus the gap are under4096m. Any true spherical overlap
has a shorter chord, so all possible blockers are in the 27 neighboring
Cartesian 4096m buckets even at a pole or the date line. The existing exact
geographic distance remains the final predicate. Local bucket rank preserves the
old insertion-order conflict message, including reordered valid saves.

During load the owner builds temporary derived buckets and rejects overlaps
before publishing any state or indexes. It rebuilds the actual live buckets
after full resource/receipt validation. Cancelled buildings are removed.
Generic non-spherical test/provider objects retain their original full scan.
No new save fields, altered spacing, resources, ownership, or placement rights.

Actual Godot 4.8 Linux regression: 1,136/1,136 assertions, 1,024 real accepted
construction plans spread over the metric sphere using a terrain-only test
fixture (actual great-circle distance, no manufactured ledger). True date-line
and polar overlaps detected; 96 old-vs-new exact decisions equal. Old broad
phase 51,456 exact distance calls versus indexed48; one host observation
83,852µs→2,319µs including query overhead. Full dispersed restore requires0
exact pair tests vs old523,776 possible pairs, restores original records,
rejects intentionally overlapped corrupted snapshot without live changes,
and retains valid reordered first-blocker semantics. Dense local settlements
may retain more candidate comparisons, capped by the existing1024 records;
these are not physical Android FPS or native OriginAI scaling claims.
