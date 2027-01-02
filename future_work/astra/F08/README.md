# AS-F08 — District indicators

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Compare tile-level access and congestion against editable district thresholds. An industrial-era switch enables relative land value and rent pressure indices without charging anyone.

From the repository root run the following with standard CPython 3.12, assertions enabled and no third-party packages.

```sh
python3 future_work/astra/F08/run.py
```

A passing run prints `F08 PASS`. Any assertion failure exits with a nonzero status. Timings, where present, describe this host only.

## Limits

Scores are illustrative. Service and traffic counts are synthetic observations. Recommendations have no automatic spending authority.

## Next step

Consume real service coverage and route throughput, then calibrate thresholds against saved scenarios.
