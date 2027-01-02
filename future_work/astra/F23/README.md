# AS-F23 — Warehouse distribution

Future prototype — not integrated. Baseline `8a5eff732c53d4022d45c775a63386799b37a420`.

Each day, a shared road offers 20 units of hauling capacity less occupied slots. Market acceptance, local reserves and ordered goods policies constrain deliveries. Finite refrigeration energy protects milk. When power runs out, spoilage affects unhauled stock including reserves. Tests compare six-day throughput under five congestion levels.

Run from the repository root with Python 3.12 and assertions enabled.

```sh
python3 future_work/astra/F23/run.py
```

Two consecutive local runs produced the same result.

```text
AS-F23 PASS days=6 road_busy_pct=0,25,50,75,100 delivered=90,90,60,30,0 outage_waste=21 failures=0
```

**Limits and next step**

Single daily delivery step and fixed market capacities. Replace synthetic road occupancy and refrigeration energy with dispatch and grid measurements.

Refrigeration supply must be a nonnegative integer. Hauling priorities accept an ordered iterable with each good exactly once. Materialize one-shot iterators before validation and dispatch. Rejected priorities leave the day's power, stock and manifests unchanged.
