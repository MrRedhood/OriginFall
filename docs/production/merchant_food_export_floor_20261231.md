# Merchant food export floor — 31 December 2026

All completed independent-city materials yards, trade warehouses and eligible
regional-arrival terminals now reject a new export of a merchant-tradable food
if it would leave less than one daily ration per actual living resident.
Currently the only merchant-listed food SKU is `wild_apple`; the safety floor
counts **all** eligible unreserved food through the real survival owner's ration
projection, rather than protecting apples alone. This includes children and
elders, excludes deceased residents, and does not count stock already held by
other owners. It is a one-day minimum guard, not a guarantee of future harvest.

The selected trade desk shows current available/protected/surplus rations in
the existing wrapped history text. Quotes expose the remaining reserve, and
a denied quote explains the permitted surplus. Confirmation re-runs the
authoritative quote at the settled game day; a previously valid quote cannot
bypass a subsequent shortage. The existing optional per-resource "Keep at
least" control may retain more. Nonfood exports, real purchases, existing
seasonal fuel warning, merchant standing, one-use regional delivery proofs,
finite stock and OriginCoin receipts are unchanged.

No new currency, fee, passive income, stock reservation, save fields or
historical restrictions are created. Past valid trade receipts still restore;
the upcoming reserve is derived from the live restored survival owner. This
is not a general ban on the normal use of food by other production owners.

The ordinary expanded merchant city regression uses genuine gathered material,
funded construction, named production, real research and immutable merchant
stock. An independent copy of the paid city holds previously owned edible
stock in an explicitly labeled test-only escrow to exercise an exact one-unit
surplus, then verifies the actual owner, stale confirmation, stock/currency
conservation and normal restore. Its fixture hold is never retained in the
ordinary city save. Physical Android performance is not asserted.

Host Godot 4.8 evidence on aggregate `acf4d445` plus this change:
`EXPANDED_MERCHANT_GOODS_QA checks=211 failures=0` (17 goods, 25 genuine
mixed legacy/new transactions, day 82, player OriginCoin 27 / merchant 11,973,
state SHA-256 `5b033d8d6d8d3f0e2a1e88a52c497ec1419e5258a94fee94e1583dff84a4d2e0`).
The complete inherited warehouse scenario finished with
`WAREHOUSE_MATERIAL_TRADE_QA checks=231 failures=0` (cumulative, not an
additional 231 separate tests), day 89, player 20 OriginCoin, capacity 5,000,
state SHA-256 `3bc199c27e99de9c3be996dc895f4b4b7268f0050c3625e8838487d7a7896eae`.
The real trade desk denied the protected quote and displayed one remaining
surplus unit; ordinary schema 1/3 receipt histories and saves were preserved.
