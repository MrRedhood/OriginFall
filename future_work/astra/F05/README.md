# AS-F05 — Emergency dispatch

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Earliest predicted arrival reserves one qualified worker, one compatible vehicle and a round trip of fuel. Arrival checks route validity. A closure aborts care while retaining the reserved cost.

From the repository root run the following with standard CPython 3.12, assertions enabled and no third-party packages.

```sh
python3 future_work/astra/F05/run.py
```

A passing run prints `F05 PASS`. Any assertion failure exits with a nonzero status. Timings, where present, describe this host only.

## Limits

Uses F04. The depot model conservatively expires every route on any network edit. Only the receipt history round-trips through JSON.

## Next step

Connect witnessed fuel debits, patient state and return tracking to the live calendar.
