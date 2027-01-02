# AS-F24 — Powered plywood factory

Future prototype — not integrated. Baseline `8a5eff732c53d4022d45c775a63386799b37a420`.

A finite crew builds BLD-000159 in three paid stages. A mechanic commissions a motor and services it after two batches. Each production hour consumes energy and requires distinct trained operators. One active batch and one finished batch bound the buffers. The exact plywood_panel stock bill, minimum time, labor, worker cap, stage requirements and maintenance quantities match the baseline production_catalog.json and building_definitions.json.

Run from the repository root with Python 3.12 and assertions enabled.

```sh
python3 future_work/astra/F24/run.py
```

Two consecutive local runs produced the same result.

```text
AS-F24 PASS build_hours=916 batches=3 plywood=30 loss=6 energy=42 buffer_cap=10 failures=0
```

**Limits and next step**

The motor, two energy units per active hour, eight-hour service and wear interval are proposed fixture rules. Bind paid equipment, operator credentials and hourly grid authorization to their owners before integration.

Construction stages, maintenance visits and production jobs now have separate receipt dictionaries. A batch named `service-945` cannot collide with a maintenance visit at hour 945. The fixture records two offcut units per completed batch, with no additional sellable output. The supply tests cover shortages before building and service, loss of power and safe resumption.
