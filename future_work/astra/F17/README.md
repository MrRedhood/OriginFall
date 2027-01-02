# AS-F17 · Severe weather

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Replays warning, impact and repair days for fire, flood, frost and storm. Requires road access, named responder, fuel and open beds for evacuation. Validates recorded payments by replay and rejects a changed repair bill.

Run from the repository root using Python 3.12 with assertions enabled.

```sh
python3 future_work/astra/F17/run.py
```

**Limits.** A single staffed vehicle and fixed severity. The replay uses a trusted starting fixture and treats the hazard sequence as external input.

**Next step.** Supply weather events and validate destination capacity and travel receipts against the road network.
