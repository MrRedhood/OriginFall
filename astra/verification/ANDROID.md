# Android verification

Use an authorized spare preview profile. Record exact APK, source, ABI, Android version, RAM, GPU and whether the environment is physical, translated or emulated. An absent QEMU flag does not certify hardware.

1. Start com.originfall.preview. Use the same seed and camera with a new settlement and a separate verified large-town save. Back up prior supported saves. Do not clear the production app.
2. At each supported 1×, 2×, 3×, 4×, 5×, 8×, 30× and 120× speed, warm for 30 seconds and observe for 60 seconds. Note actual days advanced and backlog. Repeat while panning, zooming, following, building and after a sustained 15-minute run. Keep power and ambient conditions comparable.
3. Run `python3 android_profile.py SERIAL 1 results/run1` before and after each trial using the manually selected speed and unique destinations. Retain CPU, thermal and PSS logs. Counters can be unavailable. Android gfxinfo may omit the Godot SurfaceView. Compare a Perfetto FrameTimeline trace where supported with native_frame_observation process-frame p50/p95/p99. Record GPU utilization and memory from supported vendor tools. PSS is not VRAM.
4. Check cutouts, rotation and safe areas at the smallest display. Test every Plan, stock, journal and citizen control for 48 physical pixels and clipping. Background and resume while paused, mid-transfer and after autosave. Check for lost or duplicated time, people and inventory. Load an older save and compare canonical replay.
5. Repeat three times, recording ANR, crash, thermal throttling and missed touches. Compare sustained frame timing to the 35–60 FPS target. No hardware conclusion follows from parser tests.
