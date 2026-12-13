import 'package:app_update_controller/app_update_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  UpdateAction? action;
  Future<void> open(
    WidgetTester tester,
    String rules, {
    bool canUpdate = true,
  }) async {
    action = null;
    final decision = const UpdatePolicy(blockOnFailure: true).evaluate(
      '{"ios":$rules}',
      platform: UpdatePlatform.ios,
      version: '1.0.0',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                action = await showUpdateDialog(
                  context,
                  decision,
                  canUpdate: canUpdate,
                  strings: const UpdateStrings(later: 'لاحقًا'),
                );
              },
              child: const Text('Check'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'required blocks barrier and system back but allows a store action',
    (tester) async {
      await open(tester, '{"min_supported_version":"1.1.0"}');
      await tester.tapAt(const Offset(2, 2));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Update required'), findsOneWidget);
      expect(find.text('لاحقًا'), findsNothing);
      await tester.tap(find.text('Update now'));
      await tester.pumpAndSettle();
      expect(action, UpdateAction.update);
    },
  );
  testWidgets('dismissal and localized deferral both return later', (
    tester,
  ) async {
    for (final back in [true, false]) {
      await open(tester, '{"latest_version":"2.0.0"}');
      expect(find.text('لاحقًا'), findsOneWidget);
      if (back) {
        await tester.binding.handlePopRoute();
      } else {
        await tester.tap(find.text('لاحقًا'));
      }
      await tester.pumpAndSettle();
      expect(action, UpdateAction.later);
    }
  });
  testWidgets('maintenance, strict failure and no destination offer retry', (
    tester,
  ) async {
    for (final rules in [
      '{"maintenance_mode":true,"maintenance_message":"Offline"}',
      'null',
      '{"exact_blocked_version":"1.0.0"}',
    ]) {
      await open(tester, rules, canUpdate: false);
      expect(find.text('Update now'), findsNothing);
      expect(find.text('لاحقًا'), findsNothing);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(action, UpdateAction.retry);
    }
  });
  testWidgets('invalid maintenance copy falls back to local text and retry', (
    tester,
  ) async {
    await open(
      tester,
      '{"maintenance_mode":true,"maintenance_message":{"en":"Closed"}}',
    );
    expect(find.text(const UpdateStrings().service), findsOneWidget);
    expect(find.text('Update now'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(action, isNull);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(action, UpdateAction.retry);
  });
  testWidgets('current skips the dialog', (tester) async {
    await open(tester, '{}');
    expect(action, UpdateAction.later);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
