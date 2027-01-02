# AS-F06 — Intersection queues

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

A grid of 2,500 intersections handles FIFO shuttles on fixed lines with intermediate boarding, eight seats and one departure per intersection per tick. Outside service is counted by district pair. Timing covers 200 routes using nearest-rank p95.

From the repository root run the following with standard CPython 3.12, assertions enabled and no third-party packages.

```sh
python3 future_work/astra/F06/run.py
```

A passing run prints `F06 PASS`. Any assertion failure exits with a nonzero status. Timings, where present, describe this host only.

## Limits

Uses F04. Travel occupies one tick per edge. Distant trips are summarized by stops. Trip IDs are retained for this finite scenario.

## Next step

Add bounded historical compaction and partial-window route crossings before long runs.
