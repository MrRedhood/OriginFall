# AS-F19 · Education credits

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Combines duplicate schools by tier, keeps independent clocks, and awards unaided discovery only when no school is active. Tests exact 250, 35, 30, 25 and 15 year boundaries, strongest 3–20% boost, branch and serial spending, and prototype schema migration.

Run from the repository root using Python 3.12 with assertions enabled.

```sh
python3 future_work/astra/F19/run.py
```

The revised clock starts on July 1. Each month takes 180,000 simulated milliseconds, so one year costs 2,160 seconds at 1×. Integer day boundaries round up within each month. Only pause and 1×, 2×, 3× and 5× are accepted. The fixture processes the whole supplied interval without a frame budget.

Schema 3 accepts prototype v1 whole days and converts v2 sub-day time proportionally, rounding down. Purchases are replayed in order. Bounds exclude impossible earned work but cannot prove historical attendance. Real staffing and production save migration remain separate.
