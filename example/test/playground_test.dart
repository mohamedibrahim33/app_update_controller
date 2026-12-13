import 'package:app_update_controller/app_update_controller.dart';
import 'package:app_update_controller_example/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'forced update retains a blocked preview after a simulated store visit',
    (tester) async {
      await tester.pumpWidget(const Playground(version: '1.0.0', build: 1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Force update'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Update now'));
      await tester.pumpAndSettle();
      expect(find.text('Access blocked'), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    },
  );
  testWidgets('Arabic prompts and RTL layout', (tester) async {
    await tester.pumpWidget(const Playground(version: '1.0.0', build: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.text('تحديث اختياري'))),
      TextDirection.rtl,
    );
    await tester.tap(find.text('تحديث اختياري'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('لاحقًا'));
    await tester.pumpAndSettle();
    expect(find.text('الدخول مسموح'), findsOneWidget);
  });
  testWidgets('strict offline failure can be retried', (tester) async {
    await tester.pumpWidget(const Playground(version: '1.0.0', build: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Offline'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Offline'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Access blocked'), findsOneWidget);
  });
  testWidgets('shipped asset selects the expected rules on each platform', (
    tester,
  ) async {
    final controller = AppUpdateController(
      source: assetSource('assets/json/update_info.json'),
    );
    await tester.runAsync(() async {
      for (final platform in UpdatePlatform.values) {
        final decision = await controller.check(
          platform: platform,
          version: '1.0.0',
        );
        expect(
          decision.status,
          platform == UpdatePlatform.android
              ? UpdateStatus.optional
              : UpdateStatus.required,
        );
      }
    });
  });
}
