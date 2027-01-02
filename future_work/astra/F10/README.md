# AS-F10 — Blueprint sandbox

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Normalize and quarter-turn a district, recompute bills and occupied cells on placement, reject stale or forged terms and refund only untouched tickets. Ten crew shifts finish the test project.

From the repository root run the following with standard CPython 3.12, assertions enabled and no third-party packages.

```sh
python3 future_work/astra/F10/run.py
```

A passing run prints `F10 PASS`. Any assertion failure exits with a nonzero status. Timings, where present, describe this host only.

## Limits

Fixed 12 by 12 test land and three sample definitions. Shifts are supplied hours, with no worker selection or terrain tests.

## Next step

Connect the plan to real definitions, terrain surveys and paid construction shifts.
