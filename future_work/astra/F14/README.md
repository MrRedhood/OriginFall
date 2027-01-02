# AS-F14 · Household waste

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Debits meals before material enters bounded bins. Vehicle movements cost fuel. Tracks load and unload, yard capacity, recycling outputs, conversion loss and burial. Checks mass after every accepted action.

Run from the repository root using Python 3.12 with assertions enabled.

```sh
python3 future_work/astra/F14/run.py
```

**Limits.** One vehicle, a fixed road star, one material class and no biological degradation.

**Next step.** Feed actual ration receipts into the collection queue and obtain road travel times.
