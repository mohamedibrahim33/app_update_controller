# Maintenance and release process

## Routine

Review new issues weekly. Label reproducible reports by platform and area. Prioritize unexpected blocks, missed mandatory updates and crash regressions. Ask for missing details once and explain any closure. Handle private reports separately. Review dependency proposals monthly, including transitive changes in the example lockfile. Keep major upgrades separate and rerun both SDK jobs.

Before each release, collect feedback from a real Android and iOS integration. Ask whether a team can recover from a bad configuration, a failed store launch and maintenance ending while the app is open. Record consent before identifying an application publicly.

## Release checklist

1. Confirm the repository owner has approved the license, version, merge and publication separately. Verify the intended main commit, issue links and clean status. Enable private vulnerability reporting. Suggested repository description is “Flutter update policies for Android and iOS with version recalls, build thresholds and maintenance mode.” Suggested topics include `flutter`, `dart`, `app-update`, `maintenance-mode` and `remote-config`.
2. Recheck [package availability](https://pub.dev/packages/app_update_controller). A missing package is no guarantee of reservation. Confirm access to the intended Google account and verified publisher domain.
3. Align pubspec and changelog, remove candidate wording for a stable launch and review breaking changes. Check release availability in both stores. Exercise the example on Android and iOS, including real store links and offline recovery.
4. Run the contributor checks on a clean checkout. Inspect the dry-run archive for secrets, local paths and unintended files. Run Verify package manually or on a reviewed tag. The workflow checks version consistency for `v*` tags and has read-only permissions. It never publishes.
5. Only after explicit authorization, use `dart pub publish` interactively from the approved commit, check the destination and account and inspect the package page. The first uploader controls a new package. For a new package, a verified publisher admin who is also an uploader can transfer it under **Admin → Transfer to Publisher**. Confirm the exact domain with the owner first. Transfer to a publisher cannot be reversed to an individual account. Follow the [official publishing guide](https://dart.dev/tools/pub/publishing).
6. After approval, tag the released commit as `v1.0.0`, link the changelog and installation instructions, verify the hosted example and monitor issue reports. If a serious defect escapes, document the impact, evaluate retraction under pub.dev rules and ship a patch. Never reuse a version.

The [roadmap](../ROADMAP.md) records unfinished work. Track real releases, downstream projects, user reports, issue handling and review activity. Avoid manufactured activity and duplicate announcements.
