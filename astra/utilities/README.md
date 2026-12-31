# Utility proposal for Dot

The base is OriginFall main at `df0fef50092eb68cadf4e9e78bca077d39536caa`. This directory has no effect on live gameplay. The diff changes only a temporary copy when run through the verifier.

## Reproduce

From a clean checkout of the base with the coding workflow's sparse source inputs and this directory, run `bash astra/utilities/verify.sh`. Use the exact official Godot 4.8 binary on PATH or set GODOT_BIN. The script copies world_generation, so use a sparse checkout without authoring archives or a stale .godot cache. It imports the project in an isolated profile and checks each test's exit code, errors and final marker. These tests use host Godot. They do not certify the Android export.

## Review and integration

Run `git apply --stat astra/utilities/utility.patch` and `git apply --check astra/utilities/utility.patch`. Only Dot should apply the patch to shared owners after checking intervening edits. Run the verifier before applying. After applying, regenerate and review live playability counts and run the full independent, save, catalog, material, UI and Android regression suites. The patch deliberately excludes canonical registries, CI workflows, generated art and release files.

### AS-U03

The Plan survey offers the nearest complete bathhouse, lift and yard. The scene passes reviewed commands through the existing settlement guard. Installation verifies the three research families, current readiness, terrain, reach and a settled day. It spends actual ceramic_pipe inventory once. Daily processing follows hygiene and consumes no extra water. No treatment output becomes potable water, stock, income, health or pollution credit.

Retirement is permanent for this proposed first version. It stops intake and drains existing mass before permitting demolition. The receipt and history remain in the save. At 2,048 records the network pauses with buffers held. A checkpoint design is required before longer service or reinstallation. A broken route must be repaired to drain. Old unconnected saves omit wastewater entirely.

The paid construction test uses controlled starting supplies, crew assignments and technology inputs. The actual full-session migration test uses normal settlement founding and validates unconnected state. A normal late-era progression through installation, a connected full-session reload, and campaign-scale history are still needed. Historical hygiene records only prove aggregate wash counts. The current day checks named visits at the selected bathhouse. Dot should review the existing early lift and yard research families and verify ceramic pipe reachability before enabling these two exact plans.

### AS-U01 and AS-U09

The proposed dispatch object reads the existing paid-construction grid survey, with one transformer per settlement and direct connections only. Each generating feeder loses one unit when producing. A successful low-voltage delivery costs one additional unit. An integral buffer holds up to eight game units and moves up to four per day. No initial charge is granted. These are game balance assumptions for review.

The standalone fixture supplies equipment requests. One owner instance must be bound to the settlement before activation. Multiple independent owners could count the same generation twice. Replay checks a candidate against independently supplied historical construction, weather, technology and requests. The prototype cannot yet restore from the ordinary save alone. Keep power designs reference-only until job reservation, actual work consumption, maintenance and save commit are atomic. No powered recipe has been enabled.
