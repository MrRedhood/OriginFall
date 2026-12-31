# One-shipment source stock protection

The Cargo panel now lets the player choose a minimum amount of the selected cargo resource to keep unlocked at the sending depot. It is a per-shipment admission guard, not an automatic trade rule, tax, new stock ledger, recurring route or a promise to prevent later manual withdrawals. The UI offers sensible values from zero to 320 and shows the number remaining after a successful quote. The existing 48-pixel touch picker is used.

The trusted command and quote both accept an optional integral `retain_units` (0–320, default zero). The owner derives the remainder from the actual source's unlocked cache lots (bounded at 64), subtracting the selected whole lot. Other resource types, previously locked outgoing shipments, cargo in transit and reserved incoming/return capacity are excluded. The floor is checked before any new destination slot, escrow, public freight fee or serial is committed. Both local and regional paid routes still require actual carriers, workers, geographic eligibility, weather/capacity and travel; there is no new simulation owner.

A rejected or stale quote does not mutate ownership. Existing accepted jobs preserve all former save/load and idempotence behavior; no new persistent rule is needed because the selected floor is checked only at admission. Existing commands without this field behave as before.

## Focused test evidence

- Actual paid local carriers: two concurrent whole shipments of 12 units each, five same-resource units retained; 80 checks passed, actual save/load reconstructed both locks and complete final stock/cargo states matched.
- Panel: 72 checks passed including rejection at empty stock, visible retained-stock quantity, and successful positive-floor touch submission.
- Existing local haul: 149 checks passed. Existing regional freight: 120 passed. Existing regional boundary/receipt-cap suite: 139 passed.

This is host Godot 4.8 verification. It does not certify Android frame rate or create long-running stock automation.
