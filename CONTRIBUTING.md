# Contributing

Start with a reproducible update scenario. Include your Flutter version, platform, installed version and build, sanitized rules and the outcome you expected. Discuss changes to defaults or the JSON contract before implementing them.

## Local verification

Use Flutter 3.35.7 or 3.38.9 for reproducible checks. CI also runs both test suites against the current stable channel. That job reports new informational diagnostics while failing on warnings and errors. The pinned SDKs enforce the formatting and lint baseline. Run the following from a clean checkout.

```sh
flutter pub get
(cd example && flutter pub get)
dart format --output=none --set-exit-if-changed lib test example/lib example/test
flutter analyze --fatal-infos
flutter test
(cd example && flutter test)
dart doc
dart pub publish --dry-run
```

Use the release SDK (3.38.9) for archive validation. A different SDK may resolve different example lockfile versions. Check the diff and keep unrelated lockfile changes out of the pull request.

Keep one concern per branch. Submit a focused pull request with tests and an explanation of any compatibility changes. Never include real credentials, device identifiers or private endpoints. See [SECURITY.md](SECURITY.md) for sensitive findings.

Useful first contributions include screen reader checks for blocking prompts, real-device reports of store return behavior, and documented build number strategies for iOS teams. Include device and OS versions and anonymize examples.
