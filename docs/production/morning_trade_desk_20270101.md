# OriginFall morning trade desk evidence — 1 Jan 2027 IST

Origin: main `0cf0be75be980d298c33d3134437ad3467de4183` (confirmed all original trade source blobs match the prior actual gameplay runtime). No branch, push, source/archive deletion, new asset, save schema or economy authority; the first reviewed improvements were integrated on main; the final popup guard was verified for follow-on integration.

## Runtime behavior

- Max is a bounded read-only call against the same session quote authority as ordinary Review; requires explicit independent confirmation. Uses current available stock, finite shared partner inventory/credits, protected keep amount, actual food-ration surplus, and exact eligible whole regional arrival lots.
- Search matches exact resource ID, name and category with natural-space or underscore IDs, case-insensitive multiword match. Stocked filters actual owned inventory in selling direction or actual merchant inventory when buying, not a claim of trade eligibility. Exact selected ID preserved when still present. No automatic replacement if filtered/expired.
- Actual physical-window controls scale independently by X/Y to ensure at least 48 display pixels. Max, Review and Confirm reject stale held action revisions. Confirm also checks visible ID, direction, quantity, site and reserve against reviewed receipt.
- Normal Review and Max reread current owner view once on demand. A new reservation or hidden selected row cannot enable a stale Confirm.
- Popup row signatures include exact ID and visible caption. Changed rows close prior popup before rebuild; unchanged display rows keep popup/selection, and exact quote validity is tracked separately. This was reproduced as open 17→1-row popup before correction.
- OriginCoin trades remain actual sale earnings and purchases only: no taxation, fees, wage minting, passive restock, automatic ordering, or new external trade routes.

## Patch chain (incremental in this order)

- `trade-verified-full-v2.patch` SHA256 a7980dda435665f82fe8216e142b30a8f78a133ea597c929bbf8bbe3177fd532: original Max/touch work and corrected terminal fixture.
- `trade-search-increment.patch` SHA256 3f8082af8b1448db37cee27c0f7cf98901186bdd6604fbf59c6a8e1a4eca6e0e.
- `trade-fresh-review-increment.patch` SHA256 48539f513fba02eade8083bd62596377665f5728a6e57525a842cf332038473b.
- `trade-popup-increment.patch` SHA256 7bf002d1aec675cca0b80b4c8af24c0b5a86295a3fd12294a9ba05906cccff08.
- Full cumulative patch replacing all above from original source: `trade-final-cumulative.patch`, SHA256 08af92ac69074bbb769e57be50b42226004a8f4ee14241bb9ebb0bd560dac61d. Four files +389/-30. All incremental patch replays tested byte-for-byte, git diff --check clean.

## Actual QA

Pinned Godot 4.8 headless, isolated XDG data/config/cache per test, original trade-yard GLB SHA256 afb9a4784e578a579aa3bf17c64298307fd7923fb8d4a72daf1395808b0ce60b. Main test uses a real deterministic 30-resident paid yard, actual wilderness and named labor, no current stock/currency grant. Additional reserve test uses independent actual city restore and holds already-owned stock only.

Final popup version in isolated original project passed `PLAYER_MATERIAL_TRADE_QA checks=538 failures=0` developer and V1 policy. Final transaction amounts remain 10 logs sold for 30, 10 clay purchased for 20, player10 after both, merchant11990. Developer final state hash d53381f2077926282f210345b81d4d8a7ebb8d9d2e0f7dc26463788aa48a5682; compact V1 policy db4c60e98127eef222c9fc45e8018170514a002a7a5e05711d10262bfccc1823. Both identical to prior non-popup scenario state.

Previous fresh-review combined root snapshot (7:29 IST, includes other morning source work) was green in all ten suites, both policies: player533, terminal54, expanded232 including warehouse and 212 expanded checks, finite Bronze import38, thermal33 = 890 per policy/1780 total.

Narrow right-side city card QA matches actual HUD card minimum width/right anchor computation, viewport physical pointer/keyboard events. At 640×320 card174.8×192px, search112.4×48px, Stocked and Max48×48px, Confirm162×48px; at720×480 card245.8125×288px, search177.1875×48.375px, Stocked and Max48.375²px, Confirm227.8125×48.375px. Both final narrow scenarios passed 538/538 checks with popup safety and actual pointer/keyboard flow; physical dimensions unchanged. These are desktop/headless simulated physical-window dimensions, not a 3 GB Android device test.

Test command pattern: `XDG_DATA_HOME=<isolated> XDG_CACHE_HOME=<isolated> XDG_CONFIG_HOME=<isolated> godot --headless --path world_generation -s game/tests/verify_player_material_trade.gd`; analogous existing `verify_caravan_terminal_trade.gd`, `verify_expanded_merchant_goods.gd`, `verify_finite_metal_import_session.gd`, `verify_city_thermal_session.gd`. Compact policy set `application/config/v1_content_tier="v1"` in a separate copy. No APK or native phone run in this lane.

The combined trade/test files matched the final locally verified version at 07:37 IST. Other combined new shop plans do not grant merchant function: MaterialTrade.supports/matches remains exact three implemented sites. No new trade money/economy effects from geology/technology changes.

**Final combined result (07:39 IST):** all ten actual suites exited 0 on the 07:29 combined snapshot with final popup code, both developer and V1: paid trade538 + terminal54 + expanded232 + finite Bronze38 + thermal33 = 895 per policy / 1,790 total checks. The final narrow 640×320 and720×480 probes independently passed 538/538 each. A separate fresh copy of the actual latest root working checkout at07:38 (GDScript source manifest stable before/copy/after, SHA256 88b59e6016d79c64923bb9365b446e93069bd544834feffa0028e2612312167e) passed paid trade538/538 in both policies with exact identical transaction state hashes. All isolated commands completed; no work remains running in trade lane.

Final combined popup version: ten suites, both policies, 895/895 each (1,790/1,790 total), plus exact latest-checkout paid trade 538/538 in each policy. No additional runtime changes.
