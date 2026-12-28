# Optional actual committed movement replay

The Residents drawer offers **Replay selected resident’s actual movement**.
It is initially off, separate from the dashed **planned route** overlay. The
current native selected living ID is observed only when the world is at an
idle completed-day boundary. Exactly one ephemeral observer is active;
unchanged selection does not poll. Disarming, changing selection, leaving
the world or application focus, and restoring a checkpoint discard the old
presentation observation. Old native ABI20 builds continue to use the
existing authored walk-in-place at observed cell changes, without guessed
occupied paths.

OriginAI supplies the actual completed actor-step start and at most 12
cardinally adjacent position assignments that really committed. This is never
derived from the future planned route or inferred from distant endpoints.
The native observer stores a fixed maximum of 13 coordinates for one
resident, not historical movements; it is excluded from authoritative state
hashes and every save format. A pending day provides no partial receipt and
a save/restore cannot reconstruct its lost observation.

The frontend validates the exact world key, selected resident, completed day,
bounded actual native cells, current visible endpoint, and adjacent previous
checked visible page. No receipt is consumed if the displayed day was skipped
or coalesced, a modal map is open, the selection is different, or the native
day is unfinished. Newly created or unsupported rigs and infants never
receive fabricated movement playback. A retained rig with an authored walk
clip may replay the actual occupied centres. Each adjacent visual interpolation
uses those exact endpoints; ordinary presentation is flat, and mapped relief
samples the existing immutable actual display geometry for height only.

The replay is a time-compressed visualization (0.35 seconds minimum, up to
2.16 seconds for the bounded trace), **not actual walking speed or a subcell
simulation**. Native cell metadata, resident marker, inspected state, camera
focus and all gameplay commands remain at the final authoritative cell.
Playback cancels on new page/selection, rebase, map/background pause or stale
completed state, and returns to the exact final cell. Reopening a map or
rebuilding a same-day actor never repeats a previous movement. The normal
one-shot authored idle/walk fallback is retained when the actual trace or
suitable retained rig is unavailable.

The new API does not change route selection, time, resource ownership,
voluntary acceptance/refusal, terrain cost, health, or any other simulation
calculation. It is presentation-only; rendering never spends resources or
moves a native entity.

## Host verification

Actual native Om accepted a voluntary 20-cell planned route, then the
observer recorded his real native day-one start plus 11 adjacent committed
positions ending at (-11,0). The remaining queued plan was not used as history.
The native independent C test observed exact same compact save bytes and
state hashes on observed/unobserved worlds across different work budgets,
with partial/completed restore clearing the ephemeral observation, selection,
disarming and retirement handled safely.

- `character_qa/verify_native_committed_movement.gd`: 50 actual host checks
  including retained rig, exact final marker/metadata, replay interpolation,
  no state mutation, modal-map cancel, pending and coalesced days, and
  selection/restore guards. Native day-four result
  `9e6ded9e0852a15184d5936d384dfb3f83f08c97647fc298fce32b967e7de0c6`.
- `character_qa/verify_native_mapped_committed_movement.gd`: 15 actual host
  checks, three committed native steps in actual mapped source, nonflat
  sampled visual relief and exact final render location.
- Existing retained actor/in-place tests, planned route, native clock and
  resident inspector regressions remain in place.
- Actual previous published route ABI20 library without committed observer:
  normal voluntary travel and in-place observed motion available, observer
  reports unsupported and no translated replay starts.

These are genuine native/Linux Godot host tests, not physical Android FPS or
device performance measurements.
