# AS-F25 — Cooperative household economy

Future prototype — not integrated. Baseline `8a5eff732c53d4022d45c775a63386799b37a420`.

A household member accepts a shift for a share of finished bread. Finite bakery supplies fund every batch. The cooperative sells surplus and buys water for participating households. Tests track unmet needs, ration use, repeated shifts, double settlement, stock depletion and total OriginCoin.

Run from the repository root with Python 3.12 and assertions enabled.

```sh
python3 future_work/astra/F25/run.py
```

Two consecutive local runs produced the same result.

```text
AS-F25 PASS shifts=2 in_kind_bread=5 unmet_water=1 trade_balance=3 coin_total=15 failures=0
```

**Limits and next step**

One voluntary daily shift per member with immediate completion. Household shares depend on household size. Link to actual attendance, ownership and trading receipts.
