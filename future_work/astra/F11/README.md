# AS-F11 · Local grid

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Tests radial transformers, local fuel and solar capacity, stored charge, spill, a feeder outage and one paid repair. Each turn checks delivered energy against supply and each repair spends a tracked kit.

Run from the repository root using Python 3.12 with assertions enabled.

```sh
python3 future_work/astra/F11/run.py
```

**Limits.** One installed source, ideal storage and fixed priority. Dispatch timings are single host samples.

**Next step.** Benchmark deeper feeder trees and bind receipt IDs to paid equipment inventory.
