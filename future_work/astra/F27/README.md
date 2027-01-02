# AS-F27 — Long clock corpus

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Two seeded duration schedules run at seven rates, each with three journal reopens, a historical fixture migration, and an uninterrupted 1× control. Each job moves owned ore through escrow to processed stock and recorded loss.

Run from the repository root with Python 3.12 and assertions enabled.

```sh
python3 future_work/astra/F27/run.py
```

## Limits

Uses the F31 fixture formats and abstract hour steps. The faster rates exercise backlog only.

## Next step

Compare against the independent calendar at safe save boundaries.

## Resume validation

At each reopen, reconstruct jobs directly from the seed through the requested boundary. Check the order, timestamps, amounts and owners of every receipt, including unfinished escrow. Reject inconsistent clock, serial, due hour and journal head even inside a correctly encoded envelope. The 14 resumed runs include 56 deliberately inconsistent timers. This tests the abstract job timeline independently of frame stepping.
