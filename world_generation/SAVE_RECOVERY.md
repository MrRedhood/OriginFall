# Combined world save recovery

The local standalone OriginFall preview retains its existing schema-3 envelope
and authoritative owner snapshots. This is not a second OriginAI ledger and
does not integrate OriginAI. Production's verified 364→457 additive migration
is accepted through its existing pinned manifest. A changed or unknown schema,
world seed, atlas/environment fingerprint, component contract or receipt
identity is not silently reset.

## Current and previous generation

A normal save writes only `<world>.tmp`, flushes/closes it, reopens and bounds
the encoded bytes, checks SHA-256 and decodes/validates the entire combined
world in fresh owners. If a current generation exists, it must already be
verified. The exact current bytes are copied to `<world>.prev.tmp`, checksum
compared, then renamed over `<world>.prev`. Only afterward is the newly verified
temporary file renamed over current. The existing current is never moved away
to rotate the backup. If either replacement fails, previously committed current
or previous bytes remain. A previously validated, exact file fingerprint may
be reused during the same session only under unchanged world/catalog identity.
Stale temporary files are not candidate saves and can never win a load.
Revalidation of a temporary file is deliberate; it costs time/memory but avoids
installing malformed owner state.

This uses Godot FileAccess flush/close and same-directory rename. Local Linux
rename/reopen and interrupted-write cases are tested. It is not a guarantee of
filesystem fsync durability across sudden device power loss, concurrent
uncoordinated writers, disk failure, or untested Android filesystem behavior.
Do not launch multiple writers for one world file.

## Recovery and menu contract

- `restore_file(path)` loads only a fully valid current generation. Success
  returns owner objects, the saved view, and `restore_generation="current"`.
- On failure it returns an empty dictionary and sets `save_status` containing
  `code="current_unavailable"`, reason `current`, previous validation status,
  and `previous_available`. It never auto-loads, invents or clears a world.
- Only on a player selecting previous recovery, call `restore_previous(path)`.
  A valid current is not rolled back. Success returns `restore_generation=
  "previous"` and `save_status.can_save_recovered`.
- Do not overwrite the original when the recovered world is merely displayed.
  Normal `save()` refuses recovery-state saves and corrupt/missing-current-with-
  backup paths.
- If the player explicitly chooses to save the recovered state, call
  `save_recovered(ecology,path,view)`. It rechecks identical previous/current
  fingerprint and world, refuses unknown/different-world schemas and oversized
  or unreadable existing files, validates staged state, preserves corrupt
  current bytes under `<world>.corrupt.<SHA256>`, leaves previous intact, and
  publishes the new current. No corrupted original is silently erased.
- On successful file restore, the caller still must apply returned ecology
  owners to the live scene, rebind presenters/panels, and restore view. UI
  wording should distinguish current restore, previous restore and recovery
  save. Use `save_status.message` for clear result; `last_error` is empty
  for success. This backend does not decide when to perform an explicit user
  recovery action.

## Validation boundaries

Maximum decoded payload 48,000,000 bytes, encoded envelope 96,004,096 bytes,
structural JSON nesting at most 64 before parser allocation. Empty/oversized,
truncated, incorrectly checksummed, malformed container, incompatible world
or schema and inconsistent owner payloads are distinguished. SHA-256 detects
corruption; it is not secret-key authentication. All component restores validate
fresh owners before returning, and failed restores never swap the live owner.

The workshop must not outrun the committed ecology calendar; only the one-day
gate lag is accepted, including unfinished workshop/loose processing. Production
hour, construction day and loose day reconcile, and each manual source receipt
must match the day/hour and exact production receipt. Manual serials are complete,
contiguous, monotonic, and use only their stable namespace. Unknown external
stock, construction escrows and production jobs are rejected. A QA-only
`Session.new(true)` permits explicit `fixture:` external receipts for tests;
that opt-in cannot be saved, and a normal session refuses fixture-containing
worlds. No player API can grant stock. Latest tree generation must be felled
with zero wood after a corresponding accepted harvest receipt. Conservative
per-source edible and seed supply bounds use actual generation and elapsed
plant days; they detect impossible oversupply but are not exact historical
replay of every animal feeding or weather-limited regrowth event. Future
external inventory authorities require explicit validated bridge ownership.

## Regression reproduction

From project root, with the original 364 catalog development fixture retained
under `tests/fixtures` and current 457 catalog/compatibility manifest present:

```
godot --headless --path . --script game/tests/verify_save_recovery.gd
godot --headless --path . --script tests/verify_natural_gathering.gd
```

The regression uses deliberately isolated `user://qa_save_recovery_unique*`
test paths, not player saves. Actual reference atlas, canonical generated
PLANT:20261227:50718072:40507732, 240 timber units plus a distinct real loose
stone source transferring 10 units were used, with actual fauna present.
Source/receipt/calendar, previous generation, corrupt quarantine and exact
post-load conservation are exercised, including pending calendar continuation
through different budgets. Linux headless evidence is not physical Android
timing or memory certification.

Verified final run (Godot 4.8 stable, local Linux): 55 assertions, 0 failures,
exit 0, 53.966 s entire suite including procedural atlas, actual fauna, repeated
fresh-owner parsing, many recovery scenarios and partial-day advancement; peak
child process RSS 357,248 KiB (not a single-save latency measurement). Both
current and previous initial file hashes repeated exactly on the final run:
`642fb2adad6837ceafc66a6ef80f1917f4a50195b94fd5c14fba86a2c0789436`
and `4ad5afcbc6fd5485dff3a7e538c39a3112b1a124f940cea336aab97e675227ca`.
The prior natural gathering regression also passed, actual wild apple5 and oak
timber240, wheat seed fixture, finite transfer/rollback/replay and source gates.
