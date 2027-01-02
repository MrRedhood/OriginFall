# OriginFall original music and local ambience

Entirely original programmatically composed material; no protected melodies,
external music, recordings, samples, voice models, or third-party asset
libraries were used. The complete composition and timbre synthesis source is
`tools/compose_originfall_music.py`. Original menu signature motif and
four distinct game compositions use deliberately different harmonic routes,
melodic phrasing, timing and timbres. Aman chose option C, Under an Unwritten Sky, on 2 January 2027. Its exact original Ogg master is active; the old mellow and EDM auditions remain archived, not exported. Gameplay uses warm oscillator-based felt/plucked
instruments give way to a restrained evolving horizon sheen.

- **Menu:** Under an Unwritten Sky (55.26316 seconds; airy piano/synth score in five-beat meter) loops and returns every time the
  actual menu opens again.
- **Game:** Hearth and Horizon (80s), Riverwork (64s), Fields at Dusk (72s),
  Distant Skylines (64s) play in a rotating sequence, never the menu theme.
  Tracks are composed as circular loops, with 1.4-second single-stream
  start/end fades at playlist transitions. No overlapping music players.
  Riverwork includes a 35 ms cosine micro-taper at its codec edge.
- **Ambient/SFX:** synthetic forest/wildlife chirps on actual daylight woodland
  or nearby visible wild-flyer context; wordless, indistinct synthetic crowd
  murmur only near multiple visible residents; actual camera-local rain/wind; a soft original water wash only when the actual camera-local shoreline sample and already-published local water mesh both attest proximity within 72 m; frozen water, distant shore and hidden geometry remain silent; rain/wind take precedence;
  short wooden/stony construction pulse only when cumulative nearby visible
  paid construction labor actually increases. No claim of an individual
  citizen speaking, bird calling, or nonexistent job. No ambient on the
  wide map, hidden scene, background app or disconnected menu.

One controller-owned AudioStreamPlayer for music and at most four contextual
SFX voices (birds, crowd, one shared rain/wind/water selector, one actual work pulse). Each
player max_polyphony=1. Only needed compressed streams loaded, previous
music released, intrinsic SFX gain caps leave conservative headroom even with both user channels at 100%, no native libraries, runtime synthesis, network or large
uncompressed audio buffers. Android staging explicitly checks every source
file by SHA-256 and size and caps all audio at 3 MiB. Final size **2,294,792
bytes** (2.19 MiB). The default independent gains are music 55%, ambient 65%,
and master 75%. Master/Music/Ambient each have independent volume and mute.
Preferences apply only on save; legacy schemas 1 and 2 migrate to schema 3
without losing prior master/text/graphics choices. Application pause stops or
pauses audio immediately; resume restarts the correct scene's score.
The native scene has no independent local ambience provider, so does not
pretend to supply independent city context.

## Exact decoded audio measurements

Built-in Ogg Vorbis, 32,000 Hz stereo. Decoded sample counts exactly match all
rendered lengths. All tracks and ambiences had zero clipped decoded samples.
Last-to-first sample step is no larger than normal adjacent-sample range
for the final music tracks. The stochastic rain/wind loop has normal
noise-like sample transitions. These are objective checks, not a claim of
physical phone speaker audition or measured Android RAM/FPS.

| Asset | Duration (s) | Bytes | Integrated LUFS | True/sample peak dBFS | Decoded seam step | SHA-256 |
|---|---:|---:|---:|---:|---:|---|
| originfall_theme | 55.26316 | 311,518 | -15.7 | -2.04 | 0.0000851 | 38d07845378532fd466d632359974ce42a61798beda441e42357f5ec55221f8c |
| hearth_and_horizon | 80.00 | 453,189 | -19.5 | -8.00 | 0.005642 | fd02026126cdce9b071c8e878b9c0e8e995ed0e99313cd22d3c20b12f66a1a3e |
| riverwork | 64.00 | 518,813 | -19.6 | -9.00 | 0.002646 | 1cda58b0f547344e49fbbb9fa2364ddce3194c05e3dabaa0bd490bfe16a9dac4 |
| fields_at_dusk | 72.00 | 361,352 | -20.1 | -8.80 | 0.002622 | 8e6b8d587efdf270f6696d21d0e2f991927831b24597fd1af8a3f1dd1d8d21f9 |
| distant_skylines | 64.00 | 351,992 | -19.5 | -8.20 | 0.002020 | e4992c7a268cc5a8ef2192031901f32ca48681139be947577f5196efb66ea701 |
| ambient_birds | 12.00 | 9,185 | — | -14.35 | 0.000000 | a63ac9820798984a7c2370ec549963a967c4cdd9c5ea907a2c6a9b2f801b614b |
| ambient_crowd | 8.00 | 38,628 | — | -13.24 | 0.003651 | c7c5a56e99a1031764bd93a1ad6915f037533660315b3cb2d8cab5df2ab469c4 |
| ambient_rain | 8.00 | 77,048 | — | -13.31 | 0.041025 | 6ec29439fce9ee21b0ffb37840adf0f7c49a0df924b3b706109120e3d6375e49 |
| ambient_wind | 8.00 | 51,096 | — | -14.87 | 0.010899 | 1531cc89a3ec7d99e99ea84e0c77ca70d88a45fd8062f202a0c9d4a5cafb007d |
| ambient_work | 1.25 | 11,783 | — | -8.03 | 0.000000 | 99f9ef66e959f858b7271671e9e2839818c3f12335b39c7cb05e88060b2785ad |
| ambient_water | 12.00 | 110,188 | -28.3 | -13.18 | 0.015831 | 50eb06800375221a606c5226d9eff380aef1b80001f380e0f41334dd0bb037f1 |

The original circular water wash decodes to exactly 384,000 stereo frames with no clipped samples; its last-to-first step (0.015831) is below the ordinary adjacent-sample 99th percentile (0.020408), with no exceptional discontinuity. The generator checks exact bytes via `--check --only ambient_water`. It adds no player or runtime synthesis.

## Reproducibility

Development dependencies only: Python 3, NumPy, FFmpeg with libvorbis.
`python tools/compose_originfall_music.py --check --only originfall_theme`
validates the exact selected master bytes in a temporary directory. The selected score can be independently rerendered by `verification/audio/theme_candidates/compose_five_titles.py`; the checked-in master is not transcoded. The menu player applies -3.5 dB trim to match the former title loudness, without changing the audio file or any user volume preference. The whole album can
be rebuilt with `--output-dir DIRECTORY` or checked with `--check`.
The initial title preview v1 (54.000s, 294,988 bytes, SHA-256 d73e9a18662afbee4c941670f81e51ecd5e642e00f1ce5f4d17cc5b2f420ce05) is retained outside the active runtime in `verification/audio/originfall_theme_preview_v1.ogg`. Reproduce it with `--initial-title --check --output-dir verification/audio`. Deterministic seeds, fixed stereo sample rate, bitexact encoder/muxer and
explicit serial offset avoid nondeterministic Ogg framing; exact codec
bytes can differ across FFmpeg/libvorbis versions, hence committed hashes
and verified stage are authoritative.

QA: `tests/test_city_audio_director.gd` tests actual imported tracks, one
player through menu→world→menu, sequential game playlist, independent
volume/mute, hidden/background/resume, actual local context boundary,
no duplicate work sound, and fixed five-player limit. The actual 500 km seeded bank and published river mesh verify near/far, missing/hidden geometry and frozen water; the same weather slot switches between water and rain without overlap, mutes and returns to menu. Existing menu
settings migration and graphics behavior also tested.

Focused water-enabled compact-stage result: CITY_AUDIO_QA 64/64 (Godot 4.8 headless, zero runtime errors; 5 music tracks and 5-player cap). Earlier baseline: CITY_AUDIO_QA 40/40; main menu and actual world bridge regressions passed; PREMIUM MOBILE MENU 522/522 across five viewport sizes and three accessibility scales, including actual physical music mute control. Static allowlisted staging validated for both legacy and compact V1. Selected original score decoded seam 0.0000851 (maximum adjacent step 0.178378), zero clipping and −2.0 dBFS true peak before menu trim.

The rejected EDM title audition is retained at `verification/audio/originfall_theme_preview_edm.ogg` (60s; SHA-256 5fc9b6e590757959453f32405979ec0fb648719ceda5537bf416d4609fd604fd), reproducible with `--edm-preview --check --output-dir verification/audio`. The 54-second theme remains preserved as the original preview; only the selected 55.26316-second theme is active.
