# AS-F12 · Water and sewer

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Runs 10,000 household requests through 100 branches with pressure loss, reach, sewer constraints, finite reservoir and drain capacity. Closes intake during upstream contamination and all distribution during outage. Tracks sludge, retained water, power, media and effluent.

Run from the repository root using Python 3.12 with assertions enabled.

```sh
python3 future_work/astra/F12/run.py
```

**Limits.** Abstract pressure and fully mixed storage. Previously sealed supply remains available during a source closure.

**Next step.** Bind upstream state to a watershed owner and compare pressure and service loss on actual tiles.
