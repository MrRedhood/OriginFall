# Android API35 translated emulator launcher ANR — 2027-01-01

Exact failed developer run **53034015806**, job **164218708103**, artifact **18358283592** (receipt ZIP SHA256 `a45f5c8d4950dc0979a8f717230bdde73e2e341fd5b2be932a7ad63fa1ad8d23`).

The APK installed/launched successfully and emitted the actual home marker at landscape 640×320 with Play [478,78]. Activity launcher Status OK, same OriginFall PID retained. The requested Play transition timed out. Both captured home and failure screenshots are byte-identical (SHA256 `b20843cb396a1c8bc9323b37ee8580fdb3f64c40618fff4927ba61548f1bcb1e`) and show **Pixel Launcher isn't responding**, an Android system modal over the real game. Actual window state has `Application Not Responding: com.google.android.apps.nexuslauncher` focused and OriginFall as focused app. No OriginFall fatal/script error or process change was reported. This run is failed; do not count it as passing or physical ARM certification.

Retry of only failed job requested on the original exact source. The new candidate also guards the disposable API35 translated CI emulator before the real Play tap: recognize only exact unrelated Pixel Launcher ANR focus plus actual OriginFall focused-app identity, same live PID, verified emulator, preserve before screenshot/window evidence, repeat the focus check, recover only the exact launcher package, confirm unchanged application PID and its actual focus, preserve after evidence. Then read home geometry and require the same actual menu/world markers as before. No game ANR is dismissed and no app state or assertion is skipped. If ambiguous or recovery fails, job remains red. No physical device is affected.

Actual original failure window receipt was accepted by the new exact parser. Host unit tests: catalog/launcher 10/10, follow receipts 10/10, integrated smoke helpers 23/23; 43/43 total. The recovery path must still pass an actual emulator run before claiming verified. It is CI harness robustness only, not a runtime FPS change.

### 02:18 IST — exact original-source failed-job retry succeeded

All four developer emulator lanes are now green on original d752a11, including API35 arm64-v8a translated second attempt (artifact **18359465935**, runtime_verified=true, ZIP SHA256 `433a36543b39b238da05b70cccc377178af60ab98ae474c0db308e9e98e7fc15`). This validates the temporary system-dialog diagnosis, not the unmerged recovery code. Host integration 53034015826 SUCCESS and all three native OriginAI Android lanes 53034015789 SUCCESS.
