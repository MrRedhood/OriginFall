# AS-F29 — Android read-only sampler

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

The adb harness reads API, ABI, declared GLES version, PSS, thermal status when available, PID changes and system memory. Low memory below 10% enters pressure. Recovery requires two readings at or above 16% with a running process and valid PSS.

Run from the repository root with Python 3.12 and assertions enabled.

```sh
python3 future_work/astra/F29/run.py
```

## Limits

Fixture-only validation. The live path needs adb and an authorized device. A non-QEMU result is unverified hardware. Unknown thermal data stays unknown. The monitor cannot prove a restart cause, GLES context creation or game state restoration.

## Next step

Capture separate confirmed emulator and physical traces using python3 future_work/astra/F29/run.py --serial SERIAL --package PACKAGE --samples 60. Confirm recovery against actual save generations.
