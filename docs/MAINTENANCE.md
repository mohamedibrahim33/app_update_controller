# Maintenance and release process

## Routine

Review new issues weekly. Label reproducible reports by platform and area. Prioritize unexpected blocks, missed mandatory updates and crash regressions. Ask for missing details once and explain any closure. Handle private reports separately. Review dependency proposals monthly, including transitive changes in the example lockfile. Keep major upgrades separate and rerun both SDK jobs.

Track failures involving malformed rules, store handoff and recovery from maintenance. Distinguish simulator checks from production use. Record consent before identifying an application publicly.

## Release checklist

1. Confirm owner approval for the release, check the intended main commit, issue links and clean status, and verify that private security reporting is available.
2. Recheck [package availability](https://pub.dev/packages/app_update_controller). A missing package is no guarantee of reservation. Confirm access to the intended Google account and verified publisher domain.
3. Align the pubspec version, changelog heading and release tag. Review breaking changes, test the supported SDKs and document any unverified integrations.
4. Run the contributor checks on a clean checkout. Inspect the dry-run archive for secrets, local paths and unintended files. Run Verify package manually or on a reviewed tag. The workflow checks version consistency for `v*` tags and has read-only permissions. It never publishes.
5. Only after explicit authorization, use `dart pub publish` interactively from the approved commit, check the destination and account and inspect the package page. The first uploader controls a new package. For a new package, a verified publisher admin who is also an uploader can transfer it under **Admin → Transfer to Publisher**. Confirm the exact domain with the owner first. Transfer to a publisher cannot be reversed to an individual account. Follow the [official publishing guide](https://dart.dev/tools/pub/publishing).
6. After approval, tag the reviewed commit with the corresponding version, link the changelog and installation instructions, verify the hosted example and monitor issue reports. If a serious defect escapes, document the impact, evaluate retraction under pub.dev rules and ship a patch. Never reuse a version.

The [roadmap](../ROADMAP.md) records unfinished work. Track real releases, downstream projects, user reports, issue handling and review activity. Avoid manufactured activity and duplicate announcements.
