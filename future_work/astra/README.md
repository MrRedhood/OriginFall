# Astra 6.3 future-only prototypes
No runtime or morning APK integration. Read ../../Astra6.3.md. Each task should own a small subdirectory, exact baseline and runnable isolated test. Do not commit binary outputs, source checkout copies, or credentials. Append handover every time.

## January 2 verification

The 32 isolated cases below share baseline `8a5eff732c53d4022d45c775a63386799b37a420`. See [the handover](../../Astra6.3-handover.md) for observed outputs and limitations. No game integration or phone certification is implied.

Run the full suite from the repository root with Python 3.12, Godot 4.8, Linux EGL/GLES3, Git, g++ with multilib support and a clean sibling OriginAI checkout at `33020999be6d9322372675cea72cb85af9d36e24`.

```sh
python3 future_work/astra/verify.py --originai ../ai
```

Each task also has an individual command. F05 and F06 import the F04 road model. F27 imports the F31 journal. The full runner has no device side effects. A passing host run can still report missing Android coverage.

| Task | Prototype | Evidence |
| --- | --- | --- |
| [AS-F01](F01/README.md) | Population store | Isolated test passed |
| [AS-F02](F02/README.md) | Life course | Isolated test passed |
| [AS-F03](F03/README.md) | Labor replacement | Isolated test passed |
| [AS-F04](F04/README.md) | Road graph | Isolated test passed |
| [AS-F05](F05/README.md) | Emergency dispatch | Isolated test passed |
| [AS-F06](F06/README.md) | Intersection queues | Isolated test passed |
| [AS-F07](F07/README.md) | Optional zoning | Isolated test passed |
| [AS-F08](F08/README.md) | District indicators | Isolated test passed |
| [AS-F09](F09/README.md) | Redevelopment | Isolated test passed |
| [AS-F10](F10/README.md) | Blueprint sandbox | Isolated test passed |
| [AS-F11](F11/README.md) | Local grid | Isolated test passed |
| [AS-F12](F12/README.md) | Water and sewer | Isolated test passed |
| [AS-F13](F13/README.md) | Heat and cooling | Isolated test passed |
| [AS-F14](F14/README.md) | Household waste | Isolated test passed |
| [AS-F15](F15/README.md) | Sanitation and contact | Isolated test passed |
| [AS-F16](F16/README.md) | Work injuries | Isolated test passed |
| [AS-F17](F17/README.md) | Severe weather | Isolated test passed |
| [AS-F18](F18/README.md) | Life and care | Isolated test passed |
| [AS-F19](F19/README.md) | Education credits | Isolated test passed |
| [AS-F20](F20/README.md) | Off-window supply and demand | Isolated test passed |
| [AS-F21](F21/README.md) | Multi-stop cargo custody | Isolated test passed |
| [AS-F22](F22/README.md) | Finite merchant contracts | Isolated test passed |
| [AS-F23](F23/README.md) | Warehouse distribution | Isolated test passed |
| [AS-F24](F24/README.md) | Powered plywood factory | Isolated test passed |
| [AS-F25](F25/README.md) | Cooperative household economy | Isolated test passed |
| [AS-F26](F26/README.md) | Coverage and wellbeing | Isolated test passed |
| [AS-F27](F27/README.md) | Long clock corpus | Isolated test passed |
| [AS-F28](F28/README.md) | Sliding window GLES benchmark | Software GLES3 |
| [AS-F29](F29/README.md) | Android read-only sampler | Fixture only, device pending |
| [AS-F30](F30/README.md) | Pinned OriginAI interoperability | Android x86 blocked, host investigation complete |
| [AS-F31](F31/README.md) | Receipt journal | Isolated test passed |
| [AS-F32](F32/README.md) | Tiny-screen HUD input | Headless Godot |
