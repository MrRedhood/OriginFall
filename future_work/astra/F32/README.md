# AS-F32 — Tiny-screen HUD input

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Godot 4.8 headless SubViewports test five safe areas down to 152 pixels wide. The HUD wraps controls, dispatches 50 synthetic mouse clicks and 20 accepted touch actions, follows Nikhil by identity and clamps the Camera3D distance at 5 m.

Run from the repository root with Python 3.12 and assertions enabled.

```sh
python3 future_work/astra/F32/run.py
```

## Limits

Requires godot on PATH. Mouse and screen-touch events use Godot GUI hit testing with mouse emulation disabled. The fixture checks cancellation, outside releases, secondary fingers and unsafe taps. Camera3D follows a moving Node3D, switches by identity and stops when the target disappears. Safe areas and distances are fixtures. No physical multitouch, rendered camera or screen reader test.

## Next step

Repeat with cutouts, TalkBack and actual gestures on Android before changing production controls.
