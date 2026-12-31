# Managed livestock: breeding targets and herd welfare

Scope: independent OriginFall tiled city, existing six livestock plot types. No new assets, stock types, occupations, artificial animal grants, or changes to OriginAI.

## Player operation

Open the completed managed enclosure in **Projects**, then **Herd breeding**. The default new-conception target is the actual geometric capacity, as before. Press Apply to set a whole number from zero (pause new conceptions) to that capacity. The owner accepts a policy only on a settled livestock calendar and validates actual enclosure identity, condition and geometry. A nonexistent pen, invalid target, or interrupted calendar changes nothing.

This is a soft target for **new conceptions**, not a new physical capacity or a command to remove animals. Already healthy pregnancies or eggs under incubation continue; deliveries and existing juveniles are not removed. Existing pregnancies or newly delivered animals can bring the herd above the soft target, but the original admission limit still applies. The actual enclosure remains responsible for finite grass, feed, water, workers, and conditional goods. The panel reports adults/elders, juveniles, active gestation/incubation, hungry/thirsty/low-health animals, and remaining provisions from the last prepared day. It does not assert a veterinarian or new medicinal service exists.

The setter stores only a nondefault optional `breed_target` on the existing pen record. Schema-1 legacy records omit it and restore their old behavior and exact state hash. The default command erases this optional field. Save validation rejects out-of-range, noninteger and explicit noncanonical default targets; production ownership and receipt proofs remain unchanged.

## Verified local evidence

On Godot 4.8 stable, the existing actual six-pen livestock economy regression ran **232/232 checks** (previous fixture 195), including:
- Deterministic control versus zero-target poultry branch using the same real seed and captured adult identities. A real control hen started incubation while the paused copy remained unpregnant and the fed pair remained intact.
- A separate branch paused new breeding during the control animal's actual ongoing incubation. Its recorded birth event still admitted real offspring; geometric capacity, ownership and stock reconciliation passed.
- Real project pane dispatch from a physical click at 640×320 canvas, 48-pixel minimum physical Apply control, uncommitted draft preservation, and visible owner-backed result.
- Real session command rejection on malformed target, missing pen and wrong day, default no-op, complete JSON save/load with integral policy, rejection of corrupt/noncanonical saves without changing live state, and reset to the exact legacy ecology state hash.
- The original 600-day baseline retained all original measurements: six pens, 15 real admissions, 12 births, 197 milk, 505 eggs, 14 wool, 8,965 receipts, 6,812 forage grown/grazed. Exact ecology hash `d0097fb74e08c9d4650a53d3b973accac7cdbf86766eeb6935aaa4b5a5a52020`; deterministic budget replay and original finite-ledger-cap refusals passed.

This is a host headless verification, not physical Android performance. Veterinary treatment, livestock transfer/trading, slaughter/processing goods, neonatal nursing and complete species economics remain separate work. The existing historic receipt ceilings are not changed.
