# Optional retail ration reserve

The existing OriginCoin Finance dialog now allows the player to retain one to 30 game days of ration-compatible available food before permitting optional prepared-food sales. The target is calculated from actual living population and current unreserved food units (abstract daily rations, not a forecast of harvest or future population). The default remains one day, exactly matching historical behavior. The setting is accepted only at the completed actual currency, market and stock boundary, after currency research.

No physical food is newly reserved, spawned or duplicated. The existing market's voluntary adult buyers, valid stocked recipes, willing named merchants, real wallet debit, living expense protection, atomic stock escrow and payroll are unchanged. Optional retail can consume no more than the computed surplus, and ordinary survival ration allocation can still draw the protected units as needed. Other food users are not globally blocked.

Non-default reserve settings use nested retail schema 2 with one bounded day count. The reader still accepts all existing schema 1 records/defaults, requires actual currency research for an enabled non-default policy, rejects incompatible schema/field combinations, and preserves all previous sale, receipt and payroll proof validation. Resetting to one day restores the historical nested format without deleting market history.

## Actual Godot 4.8 evidence

- Paid market owner: 105 checks passed, four actual authored shops, 30 residents, 2-day floor of 60 ration units. At exactly 60 available units, no optional sale, merchant, stock or coin mutation occurred despite real available snacks and funded residents. At 62 available units, exactly two voluntary priced purchases used two real stock units and 5 OriginCoin, leaving 60; valid stock/currency ledgers, ordinary named payroll, and essential survival rations all passed. Invalid command, old/new schema, corrupted save, currency prerequisite and default reset tests passed.
- Ordinary Session/Finance: 17 checks passed using authentic historical schema-1 fixture SHA256 `921b00f4338b6e38147895f99c1a90554ded8ec935d8287a6314c1a36342b12a`; real earned research unlock, prior default, actual compact 640×320 Finance controls, 5-day setting through public Session command, no stock/coin change, actual checksummed file restore and deterministic budget 128/1 next-day continuation.
- Existing paid retail suite: 181/181, including 4 historic paid sales/merchants, 8 OriginCoin, protected default, exact cross-owner payroll proof and idempotent replay.

Existing ordinary market migration/session suite: 12/12, exact historical 723 construction-row prefix and current full save replay. Four completed focused and previous retail/session suites total 315 checks, zero failures.

Physical Android hardware performance and actual future food supply are not certified by this host test.
