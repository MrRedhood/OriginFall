# AS-F26 — Coverage and wellbeing

Future prototype — not integrated. Baseline `8a5eff732c53d4022d45c775a63386799b37a420`.

Ninety residents in three districts compete for four finite service types by backlog and distance. Missed demand affects health, abstract disturbance events, wellbeing and worker availability. Tests contrast underserved and fully covered cities, reopen services, simulate shared staff and exhaust a finite environmental budget.

Run from the repository root with Python 3.12 and assertions enabled.

```sh
python3 future_work/astra/F26/run.py
```

Two consecutive local runs produced the same result.

```text
AS-F26 PASS residents=90 low=58.57 recovered=72.78 events_day20=190 environment_stockout_day=23 failures=0
```

**Limits and next step**

Distances use a line and coefficients are game fixtures. Calibrate against settlement observations and replace line distances with network reach.
