# AS-F04 — Road graph

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Bounded Dijkstra with positive integer travel costs, bridge and tunnel restrictions, congestion penalties, at most eight neighbors and at most 4,096 settled nodes. The benchmark reports elapsed mean per query.

From the repository root run the following with standard CPython 3.12, assertions enabled and no third-party packages.

```sh
python3 future_work/astra/F04/run.py
```

A passing run prints `F04 PASS`. Any assertion failure exits with a nonzero status. Timings, where present, describe this host only.

## Limits

The budget can reject reachable destinations. Topology edits invalidate all cached routes. Grade and time values are fixtures.

## Next step

Measure selective invalidation and chunk boundaries against a streamed map.
