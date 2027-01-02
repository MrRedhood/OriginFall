# AS-F09 — Redevelopment

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Two homes compete for crews and temporary beds. Stages draw from escrow while original occupants retain their home identity. Failed work returns unused stock, salvages half the installed fittings and records the rest as loss.

From the repository root run the following with standard CPython 3.12, assertions enabled and no third-party packages.

```sh
python3 future_work/astra/F09/run.py
```

A passing run prints `F09 PASS`. Any assertion failure exits with a nonzero status. Timings, where present, describe this host only.

## Limits

A fixed two-phase upgrade preserves the existing frame. This model reserves temporary beds but does not move rendered residents.

## Next step

Use household assignments, stage receipts and persistent failure/recovery records.
