# AS-F07 — Optional zoning

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Research and opt-in control five land uses. Placement holds land, materials and demand. Named crews contribute at most one shift per day. Finished capacity appears after the last hour.

From the repository root run the following with standard CPython 3.12, assertions enabled and no third-party packages.

```sh
python3 future_work/astra/F07/run.py
```

A passing run prints `F07 PASS`. Any assertion failure exits with a nonzero status. Timings, where present, describe this host only.

## Limits

Parcel and road availability are supplied fixtures. Mixed demand is evenly split. No cancellation or market prices.

## Next step

Bind parcels to surveyed tiles and route loss to the network revision.
