# Roadmap

## Audit · 13 December 2026

The baseline is [147f90e](https://github.com/mohamedibrahim33/app_update_controller/commit/147f90ed7c40857de6634816cf1c5d6a179ba357), the only commit on main at the start of the audit, with 137 tracked files and no release tags. The six platform runners wrap a Flutter application. The update logic lives in two Dart controllers. No package entry point, CI, release process or license existed at that revision.

| Priority | Finding | Acceptance check |
| --- | --- | --- |
| Critical | Both controllers treat every non-Android device as iOS. Malformed version segments fall back to zero. A missing store link can trap users behind a disabled action. | Evaluate explicit platforms and strict SemVer. Provide a working host callback and a retry path. |
| High | The API controller has a placeholder URL, unbounded waits, no Android release internet permission and raw exception logging. Errors silently allow entry. | Bound remote reads, validate input, expose typed errors and let hosts choose failure policy. |
| High | The splash screen waits two seconds and only logs navigation. Back can dismiss the optional dialog without continuing. | Drive navigation from a result and test dismissal and blocking behavior. |
| High | The only test expects a template counter. On Flutter 3.38.9 and Dart 3.10.8, analysis passed and the test failed at line 19. | Replace it with policy, transport, UI and example tests. |
| Medium | JSON and REST duplicate the same class and dialogs. The editor pins a local SDK path and iOS pins a signing team. | Keep the JSON contract, separate sources from decisions and make the example portable. |

Baseline `flutter pub outdated` found Dio 5.9.0 (5.11.1 resolvable), package_info_plus 9.0.0 (10.2.2), flutter_lints 5.0.0 (6.0.0) and url_launcher 6.3.2 (6.3.3 outside the local resolution). Cupertino icons were unused. Move native integrations into the host and use one HTTP client abstraction. Avoid upgrading a native plugin blindly across toolchain requirements.

## Positioning

[upgrader](https://pub.dev/packages/upgrader) checks stores and appcasts with ready-made prompts. [new_version_plus](https://pub.dev/packages/new_version_plus) includes store checks and a hosted API option. [in_app_update](https://pub.dev/packages/in_app_update) uses Android's native flexible and immediate flows. Focus here on self-hosted rules, single-version recalls, per-platform build floors and maintenance across both stores. Keep decisions reproducible in tests without plugins or a network.

## Milestones

- [x] Audit the repository, baseline checks and alternatives.
- [x] Extract a decision engine, configuration sources and explicit failure policy.
- [x] Exercise the public API, localization, recovery and mobile example.
- [x] Add contributor documentation, governance, CI and release validation.
- [x] Verify a clean installation from GitHub, Android emulator behavior and iOS simulator startup.
- [x] Preserve the maintenance block when optional display text is malformed and test recovery on retry.
- [x] Verify package layout and API documentation, and prepare the 1.0.0 release.
- [ ] Evaluate the [standalone Material library](https://pub.dev/packages/material_ui) before changing the minimum Flutter SDK. Its 1.0.0 release requires Flutter 3.44.0, while this package supports 3.35.7. Keep the current API working for existing hosts during the migration.
- [ ] Document additional compatibility evidence when available, including physical-device store handoff and live Remote Config.
- [ ] Track genuine integrations and recurring issues before prioritizing persistent caching or staged rollouts.
