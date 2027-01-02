# AS-F19 · Education credits

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Combines duplicate schools by tier, keeps independent clocks, and awards unaided discovery only when no school is active. Tests exact 250, 35, 30, 25 and 15 year boundaries, strongest 3–20% boost, branch and serial spending, and prototype schema migration.

Run from the repository root using Python 3.12 with assertions enabled.

```sh
python3 future_work/astra/F19/run.py
```

**Limits.** Uses 365-day years and six real seconds per game day at 1×. Higher speeds are isolated stress inputs. A clock bound and ordered purchase replay cannot independently verify historical attendance.

**Next step.** Reconcile calendar units and school staffing with the live ledger before mapping any actual save formats.
