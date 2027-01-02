# AS-F22 — Finite merchant contracts

Future prototype — not integrated. Baseline `8a5eff732c53d4022d45c775a63386799b37a420`.

Demand depends on unfilled inventory targets. Each reusable order books a fresh contract at a price capped by the buyer. Seller goods and buyer coin stay in escrow until delivery or cancellation. Tests reject duplicate fulfillment, negative amounts, overcommitment and unsupported transactions.

Run from the repository root with Python 3.12 and assertions enabled.

```sh
python3 future_work/astra/F22/run.py
```

Two consecutive local runs produced the same result.

```text
AS-F22 PASS prices=5,4,3,2 shipments=3 cancelled=1 goods=18 coin_transferred=66 failures=0
```

**Limits and next step**

One local commodity pair with instant settlement on explicit delivery. Connect settlement to verified arrival receipts.

Merchant order identifiers must be nonblank strings. Reserving or closing an order with a boolean, number or container fails before the ledger changes. See the shared supply tests in `future_work/astra/verify_fixes.py`.
