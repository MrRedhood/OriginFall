# AS-F30 — Pinned OriginAI interoperability

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Checks a clean MrRedhood/OriginAI checkout at 33020999be6d9322372675cea72cb85af9d36e24. Builds a real 32-bit Linux ELF with the upstream decision and cognition sources and exercises two upstream native x86_64 suites.

Run from the repository root with Python 3.12 and assertions enabled.

```sh
python3 future_work/astra/F30/run.py ../ai
```

## Limits

BLOCKED for Android x86. The pinned build.rs explicitly excludes i686-linux-android. Both OriginFall native Android scripts enumerate arm64, arm32 and x86_64 only. Host execution of the linked i386 file returned ENOEXEC and qemu-i386 was absent. No Rust cdylib, Android target or extension was certified. The standalone player ABI set is unchanged.

## Next step

Requires an upstream pin supporting i686, matching Rust target, CMake, Android NDK 28.2.13676358, API 24 linker, both GDExtensions and an x86 device or emulator smoke. Use Linux g++ with -m32 and -m64 for this probe.

## Header gates

Compile contract.c as freestanding C11 and C++17 with GCC at both pointer widths. Check sizes, field offsets, session alignment against uint64_t, capacity, versions and eight public function declarations. If ANDROID_NDK_HOME supplies the Linux API 24 i686 compiler, also syntax-check both languages against its headers. Passing these checks cannot establish Rust World alignment, runtime calling conventions or device compatibility. No upstream source is modified.
