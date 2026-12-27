# Mature plant generation provenance and finite harvest chronology

A real reference oak (PLANT:20261227:50718072:40507732) was fully felled on
day0, giving 240 wood stock and leaving its plant generation0 felled. Existing
combined save validators checked unique wood receipt per (source,generation),
exact source identity and resource amounts, but did not require enough elapsed
time for a new generation to mature. A correctly checksummed save could invent
a second whole wood receipt on day0 labeled generation1 and adjust the
persisted plant generation, wood harvest counter, production receipt and
inventory consistently. Core20 accepted the resulting 480 units. A second
actual forgery changed the existing felled source to standing mature generation1,
without adding another receipt; the previous validator loaded it, and an
ordinary in-game gathering command acquired another 240 wood. Both files now
reject invalid_components before altering the live session or either file.

Every successful gather lane requires an actual mature plant. The same plant
cannot advance generation except through its existing finite seed-bank process:
a previous dead/felled plant waits seed_delay_ticks, a new seed consumes a
stored seed, and one growth step per suitable day matures it after growth_ticks.
Initial generation0 is already mature when materialized into the procedural
world, so initial age is not treated as newly grown. Later observed mature
generations cannot precede registered day plus seed delay plus growth time.
The earliest observed date of a later generation must also be at least the
same interval after the latest prior observed mature receipt, with a
conservative one-day allowance for the *actual* detailed ecology/plant clock
lag. The current mature/felled saved plant is another observation (using upper
bound plant day including a possible partial day), so standing premature
regrowth is rejected before a subsequent real harvest can occur. Identical
generation receipts are grouped, not constrained by inter-generation waiting,
and skipped unsuccessful generations are never assumed to have matured. The
rule visits only existing receipt generation groups, not elapsed years.

Actual positive regrowth proof: reference rainforest breadfruit
PLANT:20261227:68827762:115575381; first actual full wood240 taken at detailed
ecology day1 while plant clock was still day0 (a legitimate pending
daily-boundary state). Natural seed replant occurs day30. After 2,555 actual
suitable in-game growth days it matures on day2585; before that date the
ordinary gather command rejects wood cutting. The exact valid second
generation1 wood240 is subsequently gathered and both persisted receipts
restore. The test proves the intentional one-day slack: the first receipt
ecology day1 to actual mature day2585 is 2,584 days despite the biological
delay+growth duration of 2,585 plant days. A true partial plant day with one
of two real plant records processed is saved and restored exactly en route.
Multiple same-generation actual apple edible receipts and a later finite
fruit renewal continue to work.

This is a conservative maturity impossibility check, not a reconstructed
history of weather, stress, animal feeding, every past genotype, exact
historical stocks, or all unobserved plant events. Existing plant/receipt
schema, authoritative runtime biology, resource amounts, source identity,
other save formats and authority boundaries are unchanged. No OriginAI
access or integration, no physical Android benchmark claim.

Run the regression under dedicated isolated QA XDG storage:
```
godot --headless --path . --script game/tests/verify_plant_harvest_chronology.gd
```

Verified final Linux Godot4.8 candidate (with prior Core19 and Core20 guards):
new29/29, actual natural gathering/plant ecology/seasonal growth zero failures,
bamboo86/86, early routes57/57, combined recovery55/55, independent32/32,
actual recovery UI11/11, actual original legacy flora0/published flora1/
woodland flora2 menu fixtures29/29 each. Existing 365-day actual source replay
(budgets1/64, 3 midyear reloads) retains exact ecology hash
6fc8d70596d23f078660097614c25d5d4f87fe5990c69e91f82b1190336b0adf
and production hash 1403f74a583e578a96c9f33a8b0bf6e24649bf6c01113bdaac7f8af0d6661b70.
All final targeted logs have zero Godot SCRIPT ERROR/ERROR lines. Candidate
source only in isolated overlay, no shared source or GitHub modifications.
