# AS-F15 · Sanitation and contact

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Compares fictional crowd, sanitation and capacity modifiers. Stable per-day rolls reference a present source and a resident. Reversing contact order reproduces the same history. Clinic capacity and elapsed rest determine recovery.

Run from the repository root using Python 3.12 with assertions enabled.

```sh
python3 future_work/astra/F15/run.py
```

**Limits.** Game-only probabilities and permanent immunity within the fixture. No real medical calibration.

**Next step.** Bind daily contact groups to actual attendance and water and treatment receipts.
