# OriginFall — five new title theme alternatives
These are five original instrumental options, not revisions of the old mellow or soft-EDM title. Aman selected C (Under an Unwritten Sky) on 2 January 2027. Its exact Ogg master is copied to game/audio/originfall_theme.ogg; the other alternatives remain previews. The four gameplay tracks and all ambient sounds are unchanged.

| Option | Original title | Style | Duration | Character |
|---|---|---|---:|---|
| A | First Light on the Valley | Cinematic piano and strings | 53.33 s | A hopeful three-note rise and answering phrase, gentle piano opening, growing string and cello bed. |
| B | The River’s First Bridge | Organic folk/world acoustic | 62.61 s | Flute calls and responses over wooden lute-like plucks, a soft frame-drum-like pulse and subtle shaker accents. |
| C | Under an Unwritten Sky | Ambient science fiction | 55.26 s | Spacious asymmetrical 5-beat phrasing, expressive piano, airy synthesized harmonic colors and delicate bell lights. No percussion. |
| D | A City of Tomorrow | Chamber orchestral | 50.00 s | Bright waltz-like motion, cello, lyrical violin-like leads, horn-like countervoices and restrained percussion, gradually returning to the opening. |
| E | Lanterns After Rain | Warm indie jazz | 54.55 s | Mellow syncopated electric-key textures, walking plucked bass, soft brush sounds and guitar-like accents. |

A is closest in mood to the earlier mellow title. B offers a more organic city-builder identity; C suits the future-era world; D has the clearest celebratory sense of growth; E takes a warmer, intimate direction. No candidate uses a recognizable preexisting melody, samples, third-party recordings, transcribed MIDI, or a music-generation model. All score events and oscillator/envelope/noise sound design are authored for these alternatives.

Each MP3 is a phone-friendly listening copy (96 kbps stereo); the Ogg Vorbis stereo version is the small game-ready loop candidate. Actual playback on the phone and subjective selection remain the player's choice. All files are independently decoded for length, peak/RMS, clipping, and loop seam. This execution environment does not provide usable audio input to the assistant; subjective auditory review is not claimed.

Recreate with standard Python, NumPy, SciPy and FFmpeg:
```sh
OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 python compose_five_titles.py
```
`original_scores.json` records exact harmonic charts, event timings, notes, levels, pans and instrument names. `qa_report.json` records sizes, exact SHA-256 hashes, decoded durations, levels and seam results. 
