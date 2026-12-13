## 1.0.0

First package release candidate, pending maintainer approval.

- Extracted the JSON and API demo into a single library and mobile example.
- Added per-platform SemVer rules, exact recalls, build thresholds and maintenance.
- Added bounded HTTPS reads, asset and Remote Config adapters and typed failures.
- Added localized Material prompts with retry and deferral actions. A malformed maintenance message falls back to local text without lifting the block.
- Replaced the application-only static checkUpdate method with a result-based API. See the migration notes in the README.
