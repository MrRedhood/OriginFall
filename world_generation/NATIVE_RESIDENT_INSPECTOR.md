# Native resident inspector

The Residents management page now distinguishes recorded objectives from actual
activity. The selected resident's identity, name, age, location, health,
fatigue, general practical skill, injuries and illness are copied from the
public canonical OriginAI v20 world. The resident's owned raw/processed stock
uses the existing native units and resource projection, not communal stock or
the independent planet workshop. The health detail includes explicitly
recorded medicine use and recovery on their native medical day.

The public v20 citizen view supplies goal, current plan status, long-term
purpose, progress/required and review day. The interface shows these as
recorded objective/status, not a claim the resident is visibly performing the
goal. Native route existence and destination are read independently from the
entity receipt and are updated if a voluntary travel suggestion is accepted.
Actual position is never replaced by the destination.

A bounded lookup checks only the most recent 20 retained native processing
requests. It reports an active processing lease only if the native open job
directly names the selected resident as its current worker. When none matches,
the displayed absence is scoped to this bounded window; other individual
assignments are unknown. The separate optional native work-practice record is
displayed as previous experience, not current profession. Goal selection
never implies a worker assignment, task completion, or an occupation.

Canonical v20 does not publicly expose the detailed hunger/thirst counters,
individual supply-task leases, profession assignment, or plan cause,
alternatives, and decision utility scores (earlier ABI functions are not valid
on the v20 handle). Those values remain unavailable rather than fabricated,
inferred from inventory, or extracted from private save internals. No private
memories, romantic/reproductive information or reasoning transcript is read.

## Safety and cost

The lightweight existing entity-stats query used for camera tracking is
unchanged. The new resident command is a read-only completed-day receipt from
one native entity ID and a bounded recent processing window. The session
validates receipt identity, world/day, field ranges and native stock shape;
the scene checks consistent row identity, age, health, fatigue and location.
Only the visible Residents drawer requests a detailed profile. One copied
profile is cached by exact native world key, state hash and selected ID.
Changing worlds, state, or residents invalidates this cache. Pending native
days reject detail requests; a stale UI selection displays a waiting message
rather than another resident's information. No new native ABI, game save
schema, construction authority, resource authority, or agent policy is
introduced.

## Host verification

Using Godot 4.8 and calibrated native OriginAI v20 library:

    godot --headless --path world_generation -s character_qa/verify_native_resident_inspector.gd
    godot --headless --path world_generation -s character_qa/verify_native_management_ui.gd

- 48/48 resident inspector checks: exact five-founder identity and owned
  inventory; selected resident UI; truthful unavailable data; bounded/cached
  read-only receipt; no pending or hidden-drawer requests; invalid ID and
  mismatched row rejection; actual accepted voluntary travel destination and
  subsequent timed movement; completed-day goal/status; native checkpoint
  restore; actual personally gathered food; direct native processing lease
  and completed job no longer labeled active.
- Canonical default-seed second scenario uses actual independent founding,
  legitimate native supply requests and genuine native stock reservation.
  Actual worker 3 appears directly in the native lease during the hand-tool
  request; the request completes on native day 35. Final state hash
  `6a129e57ae88d817c4418e47d257cca7933e1327987b0e2a5a6b8972dfd9ede7`.
- Existing responsive management input suite: 243/243 over four viewport
  sizes with unchanged camera input ownership.
- Native bridge compiles with strict C11 warnings. Physical Android
  performance remains unverified by these host tests.
