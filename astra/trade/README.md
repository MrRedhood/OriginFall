# Trade and carrier proposal

Reviewed base `29107a0c28d40568a531dec612be5241e8552573`. Run `bash astra/trade/verify.sh` from the current coding sparse checkout before applying the diff. The runner needs the original trade-yard GLB in the Git object store, or a working promisor remote. It copies only the existing original to a temporary project before import. Godot 4.8.stable.official.6b1d9928d headless tests use isolated profiles. No edits are enabled in the game until Dot applies and accepts the proposal.

## Proposed hooks

- **AS-T01** uses the existing live reciprocal exchange without any changes to merchant ownership, currency or receipts. The proposed orders are checked against current stock after barter.
- **AS-T03/04/06/07** propose Plan.project, demand, review, confirm and storage from city_supply_orders.gd. Read-only order forecasts account for already-held construction bills, quota inputs, fuel and food floors and measured remaining inventory. Only one explicitly rechecked order can trade per confirmation. Relative load points are authored for a subset of goods. Unknown weights reject the preview. These checks do not supersede store ownership or restrict older manual storage.
- **AS-T02/C08/C12** propose city_carrier_orders.gd for optional recurring route eligibility, current named crew and regional loss records. Manual confirmation goes through command_haul. The scheduled path requires an idle funded carrier and a day between arrival and dispatch. Existing route visibility and holds remain authoritative. Existing standing and one merchant are reused. Schedules are caller inputs and are not persisted or automatic. Further partners, maintenance, advanced freight and passenger service remain open.
- **AS-T08** retains the original currency owner. The combined runner covers powered equipment. The separate trade runner also includes finite metal imports. AS-T05 and C07 remain open.

## Evidence

| Godot fixture | Passed |
| --- | ---: |
| verify_astra_exchange.gd | 438 |
| verify_city_commissioned_power_session.gd | 162 |
| verify_caravan_terminal_trade.gd | 81 |

The new exchange fixture accelerates inherited research points. Gathering, construction, naming, stock custody, coin and day boundaries run through the actual owners. The terminal test starts from an authentic earlier save, physically separated sites and the actual elapsed caravan route. This is host evidence. Device performance and full CI are separate checks.
