# AS-F20 — Off-window supply and demand

Future prototype — not integrated. Baseline `8a5eff732c53d4022d45c775a63386799b37a420`.

The default 500 km map has 50 × 50 persistent regions. The 1,000 and 1,500 km fixtures use the same 10 km ownership grid. Integer metre coordinates use half-open bounds and row-major region IDs. The 12 km square render window slides independently, clamped at the world edge. Each intersected region is reserved in full. Background production, consumption and transfers cannot debit or credit those regions.

Run `python3 future_work/astra/F20/run.py` from the repository root. Each size runs 365 days and compares 214 daily snapshots after reload. Run `python3 future_work/astra/verify_fixes.py` for sub-region moves, edges and invalid saves.

Each row has one grain corridor, with up to two sparse stock changes per row and a maximum of 300 entries. Saves record exact focus coordinates, active region, region size and totals. Old untagged 12 km prototype saves are rejected because their IDs would silently reassign grain. Production saves are untouched. Foreground transfers and real warehouse receipts still need integration.
