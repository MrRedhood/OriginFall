# AS-F16 · Work injuries

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Derives abstract injury points from named shifts and allowed jobs. Rejects unknown exposures, duplicate shifts and unqualified care. Highest severity receives care first from a free medic with finite supplies.

Run from the repository root using Python 3.12 with assertions enabled.

```sh
python3 future_work/astra/F16/run.py
```

**Limits.** Illustrative shift points, one role per worker and one care cost.

**Next step.** Bind to occupation history, actual job output and the medicine store.
