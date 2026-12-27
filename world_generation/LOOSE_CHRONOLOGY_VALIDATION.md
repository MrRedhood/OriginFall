# Finite loose-source receipt chronology

A checksummed combined save could previously balance final renewable stock
against all recorded consumption and final elapsed regeneration while placing
accepted receipts before the resource existed. This was reproduced with
actual reference oak branch material: exact source
LITTER:PLANT:20261227:50718072:40507732:oak_branch, capacity6. Six units were
really gathered on day0 and the pool was empty. The real later unit regenerated
and was gathered on day7. Re-dating that second receipt and its counterpart
production ledger hour back to day0 kept the aggregate owner stock and final
source ledger conserved, but falsely claimed seven units at a time when the
pool contained six. Core18/19's previous validator accepted the valid-checksum
file as current.

The narrow local save validator now groups finite renewable receipts by
authoritative pool ID and day. For each real receipt date, the maximum
possible stock is increased by the number of intervening permitted refill
intervals times the source's fixed rate, clipped to capacity. It then subtracts
the exact total accepted on that date and rejects if consumption exceeds the
maximum. A final clipped advance similarly bounds the saved remaining stock.
The upper bound assumes that every possible refill succeeded; true weather,
drought, felled tree, dormant bamboo, or other missed opportunities can only
produce less stock. Since clipped addition and subtraction are monotonic, this
cannot reject any actual history satisfying the existing stock rules, and
makes no claim to reconstruct past weather. No historical days are iterated,
only distinct actual receipt days per pool. Interval counts are capped by the
verified tiny source capacity before multiplication, including huge elapsed
durations. Mixed aboveground reed choices use their existing single shared
pool, not independent availability. Nonrenewable source validation, current
runtime gathering behavior, save schemas1/2/3, receipts, ownership and
catalogs are unchanged.

The genuine forged full combined file now returns invalid_components without
swapping the live owner or altering either valid or forged file bytes. Further
cases demonstrate that even when the total interval count seems adequate,
refill cannot be accumulated while a pool stays full, and a forged remaining
unit exceeding the maximum capacity-clipped timeline is rejected. The genuine
day14 renewal remains available and exact replay is accepted.

Actual same-day receipt coverage uses reference river water source
SITE:20261227:42282904:73895421:river_freshwater, initial capacity21:
three accepted initial same-day receipts, followed by two same-day receipts
after three days of genuine +12 regeneration. Its combined save is accepted
and owner inventory conserved. The 40-million-day arithmetic test exercises
only the upper-bound helper, not a 40-million-day simulated history. Existing
shared-reed schema1/2 migration and mixed-product same-day receipt coverage
also pass. The guard is an upper-bound impossibility proof, not exhaustive
historical weather reconstruction or authentication of user file contents.

Run:
```
godot --headless --path . --script game/tests/verify_loose_chronology.gd
```
Use isolated QA XDG storage; fixture names are dedicated and not player files.
No new authority, OriginAI access or integration, or Android device/FPS claim.

Verified final Linux Godot4.8 candidate (with Core19 resident identity check):
new chronology20/20, existing shared reed37/37 (migrated schema1/2 and
multiple same-day mixed products), loose sources zero failures (actual partial
day save), bamboo86/86, early routes57/57, regional routes60/60, combined
save recovery55/55, independent32/32, actual recovery UI11/11, and original
legacy flora0/published flora1/woodland flora2 menu fixtures29/29 each.
The existing 365-day actual source replay (budgets1/64, 3 midyear reloads)
is unchanged: ecology hash
6fc8d70596d23f078660097614c25d5d4f87fe5990c69e91f82b1190336b0adf,
production hash 1403f74a583e578a96c9f33a8b0bf6e24649bf6c01113bdaac7f8af0d6661b70.
No source or GitHub mutation was made outside the isolated candidate overlay.
