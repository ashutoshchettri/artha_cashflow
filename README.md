# artha_cashflow

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Release builds

Always ship release builds. A debug APK is several times larger — it is "fat",
carrying all three ABIs in one file, where the release APKs are split per
architecture. `tool/build_android.sh` wraps the size-oriented flags so they are
not forgotten:

```bash
tool/build_android.sh bundle   # AAB for Google Play (default)
tool/build_android.sh apk      # per-ABI APKs for direct distribution
```

It applies `--split-per-abi`, `--obfuscate` and `--split-debug-info`. Keep the
`build/symbols` directory the build writes: crash reports cannot be
symbolicated without it.

## Bundled fonts

The fonts in `assets/fonts` are subset to the glyphs the app actually draws, so
their full family cuts are not shipped. If you add a font or start rendering
characters from a new script, regenerate them:

```bash
pip install fonttools
python3 tool/subset_fonts.py
```

The script unions every character in `lib`/`test` with a fixed Latin,
punctuation, currency and arrow margin, and reports the size change. Characters
outside the subset fall back to the device font.
