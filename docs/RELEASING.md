# Release builds

Run on macOS with Xcode or Command Line Tools and Swift 5.9+.

```sh
swift test
bash scripts/package.sh
```

The package script builds both arm64 and x86_64, merges them with lipo, checks both slices, creates a read-only compressed DMG with an Applications shortcut, verifies it and writes a SHA-256 checksum. Default builds are ad-hoc signed, not notarized.

For Developer ID distribution, configure your own signing identity and a notarytool Keychain profile locally. Never commit credentials:

```sh
CODESIGN_IDENTITY="Developer ID Application: YOUR NAME (TEAMID)" \
NOTARY_PROFILE="your-notary-profile" bash scripts/package.sh
```

The script signs with hardened runtime, submits the DMG, staples and validates the ticket. Publish a notarized package only after verification succeeds. Signing identities and Notary credentials are not stored in this repository.

Check the bundle version, verify the image contents, test a fresh installation on both Mac architectures when possible, and upload the DMG and checksum to the matching GitHub Release.

## Interface translations

The catalog lives in Sources/MonitorCore/Translations.swift. Column order matches AppLanguage.allCases in Localization.swift; keep English keys unique and preserve positional placeholders. Run swift test to check all 14 languages before release.
