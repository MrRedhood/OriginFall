# Native settlement supply desk

The Settlement tab now exposes actual native communal stock, a read-only
material target assessment, and voluntary supply requests. It does not
convert native units into independent OriginFall resources, directly gather
on behalf of a resident, or assign a worker.

- Basic shelter (10 wood, 4 stone, 2 fiber) and basic storage (8 wood,
  6 stone, 2 fiber) amounts are the pinned native structure recipes.
  The primitive hand-tool target comes from the public native recipe ABI.
  A completed structure or active construction is not treated as a new
  unreserved material shortage. The "Use first missing material" control
  fills only the resource and quantity fields; it never posts a request.
- Requests specify one of the six native raw materials, 1–1,000 **additional**
  delivery units and a priority of 0–100. A living adult at the selected
  camp cell can propose a request; the native engine validates actual
  membership, duplicate open requests, and task limits. Higher priority
  influences voluntary work selection; it does not override survival or
  guarantee delivery. Pending days and playing/stale views suspend controls.
- Open request details show the actual native task ID, resource, priority,
  posted day, delivery progress and leased-worker count. A request without
  workers is waiting, not guaranteed refused. Individual worker IDs and
  refusal counts are not available from the canonical v20 supply receipt.
  No individual assignment or profession is inferred.
- Native cancellation ends an open supply task and releases its worker
  leases. It does not refund or remove earlier delivered communal stock.
  There is no in-place priority-edit API; a different new request must be
  explicitly posted after cancellation, if appropriate.
- Canonical ABI20 supplies a task receipt by exact ID, not a full history
  enumeration. The desk locally remembers at most 24 actual accepted or
  looked-up request IDs for the current native session. Only a selected
  request is queried, with a state/selection-keyed read cache. The local
  tracking index clears when the native handle changes; task records and
  reservations remain in the native save. Use **Find ID** to look up a known
  saved request after reload. Evicting a local ID never removes a native task.

The existing native stock owner, day scheduler, save schema, actor autonomy
and building/processing systems stay unchanged.

## Actual host tests

Godot 4.8 with the calibrated OriginAI v20 host library:

    godot --headless --path world_generation -s character_qa/verify_native_supply_desk.gd

49/49 checks: real zero-supply canonical arrival and day3 independently
founded camp; exact shelter/storage/hand-tool shortage fill with no mutation;
real GUI priority85 wood and priority20 stone proposals (zero initial delivery
and leases); duplicate and nonmember refusals; pending-day read/cancel
rejection and exact unchanged partial hash. The wood proposal's first unit
was actually delivered on day16 while lower-priority stone remained at zero.
Native cancellation retained that delivered communal stock, closed the lease
and rejected a repeated cancel. Native task records and owner state hash
restored through a checkpoint; both closed and open task IDs were found by
exact lookup. Stone finished actual delivery on day30. The completed task
cannot be cancelled. Final primary state hash:

    0514d49b5ad664a317f8a28bfb7a968d9957b84460f2e8f51e1cb609b36eef80

A separate loaded checkpoint was used to post/cancel 26 genuine native
requests; the local list retained 24 while the oldest native record still
existed and could be found exactly by ID. No synthetic request records were
injected. Actual responsive drawer regression passed 243/243 at four
landscape viewport sizes. Physical Android frame performance is unverified.
