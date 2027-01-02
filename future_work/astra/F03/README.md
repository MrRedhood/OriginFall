# AS-F03 — Labor replacement

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Higher-priority vacancies choose the nearest available qualified worker with a stable identity tie-break. Logged hours promote apprentices. The next shift can replace an absent worker.

From the repository root run the following with standard CPython 3.12, assertions enabled and no third-party packages.

```sh
python3 future_work/astra/F03/run.py
```

A passing run prints `F03 PASS`. Any assertion failure exits with a nonzero status. Timings, where present, describe this host only.

## Limits

Distance is one-dimensional. No commute delay, household restrictions or wages are inferred.

## Next step

Use measured routes and verify unique worker authorization against the career ledger.
