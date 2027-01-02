# AS-F02 — Life course

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Annual transitions for 40 birth cohorts. School entry starts at six, passing each tier unlocks the next, and study stops after 30. Reciprocal family events start at 18, followed by retirement at 65.

From the repository root run the following with standard CPython 3.12, assertions enabled and no third-party packages.

```sh
python3 future_work/astra/F02/run.py
```

A passing run prints `F02 PASS`. Any assertion failure exits with a nonzero status. Timings, where present, describe this host only.

## Limits

Synthetic enrollment delays and dropout rates illustrate state transitions. Family links are test pairs. Cohorts enter externally.

## Next step

Connect school attendance, family choices and permanent life-event identities to a single calendar.
