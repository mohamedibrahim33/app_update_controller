# Contributor instructions for coding agents

- Work on a focused feature branch. Preserve history and avoid unrelated runner changes.
- Keep public exports in lib/app_update_controller.dart. Keep policy checks independent of BuildContext, navigation, plugins and state managers.
- Preserve the documented JSON fields, platform isolation and explicit error behavior. Add regression tests for changes in precedence and any new callback path.
- Keep optional SDKs in the host. Use fake clients and deterministic fixtures in tests.
- Use English for code and documentation. Localized user-facing strings belong in translation examples.
- Follow the checks in CONTRIBUTING.md. Report missing credentials or untested devices precisely.
- Never include secrets or signing identities. Do not merge, publish, force-push or change licensing without owner approval.
