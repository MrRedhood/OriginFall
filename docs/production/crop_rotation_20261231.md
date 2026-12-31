# Optional two-crop field rotation

The existing auto-sow settings accept one optional explicitly selected second crop that must be different from the primary and be genuinely compatible with the same researched field. The selected seed-retention floor applies independently to whichever crop is next. The panel shows the selected pair and next expected crop. The next crop waits for its own suitable sowing season, weather, owned seed and spare named farmer capacity; it does not silently substitute the other crop.

Rotation starts with the primary crop, and advances only after a genuine completed harvest of either selected crop after configuration. A failed or expired crop never advances the sequence; manual sow remains valid and an unrelated genuine manual harvest does not affect the chosen pair. Editing the same pair's retained floor preserves its established harvest sequence. The existing historical crop cycles and verified harvest receipts remain sole authority. A bounded derived per-field/crop last-harvest index is reconstructed from those validated records on restore; it is not a competing persisted history.

Nonempty rotation settings use component schema 6; regular auto-sow-only remains schema 5, and all older existing weather/residue/auto-harvest formats remain unchanged. Both selected crops are validated against field type, world revision and actual researched requirements. Existing day/budget, bounded 16-policy, one-order/day and 512-cycle history limits remain. No fertility bonus, increased yield, seed creation, additional worker obligation or altered crop weather effects are introduced.

## Actual Godot 4.8 host verification

- Focused rotation owner and touch panel: 34 checks pass. Real paid 1×1 field, genuine wheat harvest day371 (3 grain and 1 straw, unchanged), next barley waits for its season, unharvested barley expires day870 without changing the sequence or producing stock, retry barley genuinely harvested day1054 (3 units, unchanged), next returns to wheat. Exact historical seed/harvest receipt ownership and restore match; unrelated actual manual millet crop yields 3 and leaves pair unchanged. Duplicate/unsupported crop and forged schema rejected; removing alternate returns schema5.
- Ordinary historical named Session: existing auto-sow scenario extends to 27 checks, including actual public second crop authorization on pending primary, expected primary before genuine harvest, checksummed schema6 save/ordinary restore and subsequent actual named planting. Natural buckwheat stock retained three; farm state SHA256 `750d763d04c820b3a8f30ebcab112b1497cced29d1de39b19c6a2f595e707513`.
- Existing simple auto-sow109/109, auto-harvest254/254, actual auto-harvest Session26/26, manual crop64/64 and crop weather41/41 regressions passed. Total 555 checks, zero failures.

This is explicit rotation order logic, not a new agronomic fertility simulation or physical Android performance certification.
