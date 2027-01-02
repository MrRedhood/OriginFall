# AS-F13 · Heat and cooling

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Tests separate thermal networks, hop limits, housing insulation, fuel order and cold, hot and neutral weather. Tracks per-family actual comfort and input use.

Run from the repository root using Python 3.12 with assertions enabled.

```sh
python3 future_work/astra/F13/run.py
```

**Limits.** Abstract per-turn energy with one capacity budget. No thermal inertia or shared circuit owner.

**Next step.** Connect household IDs, weather samples and electricity allocations to the district ledger.
