// Renders docs/screenshots from the sample data:
//   flutter test tool/screenshots_test.dart --update-goldens
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:splitpay/app.dart';

import '../test/support.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> shoot(
    WidgetTester tester,
    String name,
    String path, {
    Brightness brightness = Brightness.light,
    Future<void> Function()? prepare,
  }) async {
    debugDisableShadows = false;
    try {
      final app = await pumpApp(tester, brightness: brightness, user: path == '/welcome' ? null : 'deniz');
      tester.view
        ..devicePixelRatio = 2.5
        ..physicalSize = const Size(390, 844) * 2.5;
      var target = path;
      if (path.contains(':tour')) {
        final ledgers = await app.repository.ledgers();
        final tour = ledgers
            .expand((ledger) => ledger.expenses)
            .firstWhere((expense) => expense.currency == 'EUR');
        target = path.replaceFirst(':tour', tour.id);
      }
      // Pushed like a real visit, so the back button shows.
      path.startsWith('/groups/') ? unawaited(app.router.push(target)) : app.router.go(target);
      await tester.pumpAndSettle();
      await prepare?.call();
      await tester.pumpAndSettle();
      await expectLater(find.byType(SplitPayApp), matchesGoldenFile('../docs/screenshots/$name.png'));
    } finally {
      debugDisableShadows = true;
    }
  }

  const trip = '/groups/group-trip';
  testWidgets('welcome', (tester) => shoot(tester, 'welcome', '/welcome'));
  testWidgets('groups', (tester) => shoot(tester, 'groups', '/'));
  testWidgets('group', (tester) => shoot(tester, 'group', trip));
  testWidgets('settle', (tester) => shoot(tester, 'settle', '$trip/settle'));
  testWidgets(
    'settle dark',
    (tester) => shoot(tester, 'settle-dark', '$trip/settle', brightness: Brightness.dark),
  );
  testWidgets('groups dark', (tester) => shoot(tester, 'groups-dark', '/', brightness: Brightness.dark));
  testWidgets('expense', (tester) => shoot(tester, 'expense', '$trip/expenses/:tour'));
  testWidgets('members', (tester) => shoot(tester, 'members', '$trip/members'));
  testWidgets('stats', (tester) => shoot(tester, 'stats', '/groups/group-home/stats'));
  testWidgets('notifications', (tester) => shoot(tester, 'notifications', '/notifications'));
  testWidgets('payment', (tester) => shoot(tester, 'payment', '$trip/pay?from=deniz&to=mert&amount=100000'));
  testWidgets(
    'new expense',
    (tester) => shoot(
      tester,
      'new-expense',
      '$trip/new-expense',
      prepare: () async {
        await tester.enterText(find.byKey(const Key('amount')), '36');
        await tester.enterText(find.widgetWithText(TextField, 'Ne için?'), 'Müze girişi');
        await tester.tap(find.byType(DropdownButton<String>).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('€  EUR').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Eğlence'));
        FocusManager.instance.primaryFocus?.unfocus();
      },
    ),
  );
}
