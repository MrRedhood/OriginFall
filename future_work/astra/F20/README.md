# AS-F20 — Off-window supply and demand

Future prototype — not integrated. Baseline `8a5eff732c53d4022d45c775a63386799b37a420`.

The requested 1,500 km square and the newer 500 km square both use 12 km cells. The smaller map clips its final row and column to 8 km. The foreground holds a single reserved region. Each row has one finite-throughput trade corridor. A foreground partner prevents trade across the boundary while its neighbor continues production or consumption. JSON stores absolute day, counters and sparse deviations from opening stocks. A replay checks every day after a checkpoint.

Run from the repository root with Python 3.12 and assertions enabled.

```sh
python3 future_work/astra/F20/run.py
```

Observed run including the additional size used by 7129850.

```text
AS-F20 PASS km=1500 cells=15625 days=365 replay_days=214 peak_deltas=151 bytes=1680 shipped=196811 failures=0
AS-F20 PASS km=500 cells=1764 days=365 replay_days=214 peak_deltas=54 bytes=579 shipped=65053 failures=0
```

**Limits and next step**

Coarse grain only. Untouched hinterland stays in equilibrium. Window moves are grid aligned. Connect boundary stock transfers to the foreground ledger before integration.
