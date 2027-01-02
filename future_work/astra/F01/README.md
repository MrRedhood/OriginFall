# AS-F01 — Population store

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Packed identity and household arrays with 64 households per visible district, deterministic names and durable death rows in a disposable SQLite file. Slot replacement assigns a fresh identity.

From the repository root run the following with standard CPython 3.12, assertions enabled and no third-party packages.

```sh
python3 future_work/astra/F01/run.py
```

A passing run prints `F01 PASS`. Any assertion failure exits with a nonzero status. Timings, where present, describe this host only.

## Limits

The scan is linear. Peak Python allocations exclude SQLite native buffers, file storage and process overhead. Reopening checks archival history only.

## Next step

Benchmark indexed district paging, persistent save generations and Android PSS before raising population limits.
