# AS-F21 — Multi-stop cargo custody

Future prototype — not integrated. Baseline `8a5eff732c53d4022d45c775a63386799b37a420`.

Two shipments compete on a shared caravan, ship, rail and road route. Cargo moves between a reservation at a named stop and custody of the in-transit mode. Arrival spends the recorded spoilage exactly once. Stock plus cargo plus loss stays constant. Fuel is the only freight charge.

Run from the repository root with Python 3.12 and assertions enabled.

```sh
python3 future_work/astra/F21/run.py
```

Two consecutive local runs produced the same result.

```text
AS-F21 PASS modes=4 deliveries=2 units=11 spoilage=8 fuel_spent=20 queued=5 failures=0
```

**Limits and next step**

One fixed route with abstract fuel including caravan provisions. Attach route choice and vehicle occupancy to the navigation model.

## Interruption rules

In this fixture, a closure blocks departures. Vehicles already in transit reach the next stop. While waiting, cargo stays reserved and incurs no repeated per-leg spoilage. Cancelling at a stop releases the remaining units into that stop's stock. Fuel and lost goods stay spent. An in-transit or completed booking cannot be cancelled. Cancelled IDs cannot be reused.

The freight matrix in `future_work/astra/verify_fixes.py` covers 8,400 pairs of loads with fuel budgets from 0 to 20 and a five-day closure of each mode. It checks daily conservation, cancellation and full-fuel arrivals.
