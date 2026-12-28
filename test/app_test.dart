import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:splitpay/domain/balances.dart';
import 'package:splitpay/domain/models.dart';

import 'support.dart';

const trip = 'group-trip';

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).last;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the demo opens from the welcome screen', (tester) async {
    await pumpApp(tester, user: null);
    expect(find.text('Toplam alacağın'), findsNothing);
    await tapText(tester, 'Demoyu aç');
    expect(find.text('Kaş tatili'), findsOneWidget);
  });

  testWidgets('add an expense, pay the debt, approve it', (tester) async {
    final app = await pumpApp(tester);
    Future<Ledger> ledger() async =>
        (await app.repository.ledgers()).firstWhere((ledger) => ledger.group.id == 'group-office');

    // Deniz enters a pizza night with Mert.
    app.router.go('/groups/group-office');
    await tester.pumpAndSettle();
    await tapText(tester, 'Harcama ekle');
    await tester.enterText(find.byKey(const Key('amount')), '500.50');
    await tester.pumpAndSettle();
    expect(find.text('250,25 ₺'), findsNWidgets(2));
    await tapText(tester, 'Harcamayı kaydet');
    expect(find.text('Ne için harcandığını yaz.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Ne için?'), 'Gece pizzası');
    await tapText(tester, 'Harcamayı kaydet');
    expect(find.text('Gece pizzası'), findsOneWidget);
    expect(netBalances(await ledger()), {'mert': -25025, 'deniz': 25025});

    // Mert pays; nothing changes until Deniz approves.
    app.repository.actAs('mert');
    await tester.pumpAndSettle();
    await tapText(tester, 'Kim kime ödeyecek?');
    await tapText(tester, 'Öde: Deniz Aksoy');
    await tapText(tester, 'Ödedim, onaya gönder');
    expect(netBalances(await ledger())['mert'], -25025);

    app.repository.actAs('deniz');
    app.router.go('/groups/group-office');
    await tester.pumpAndSettle();
    await tapText(tester, 'Aldım, onayla');
    expect(netBalances(await ledger()), {'mert': 0, 'deniz': 0});
    expect(find.text('Hesabın kapalı'), findsOneWidget);
  });

  testWidgets('the demo can be seen as someone else', (tester) async {
    final app = await pumpApp(tester);
    app.router.go('/profile');
    await tester.pumpAndSettle();
    await tapText(tester, 'Zeynep Kaya');
    await tapText(tester, 'Gruplar');
    expect(find.text('Kaş tatili'), findsOneWidget);
    expect(find.text('Bizim ev'), findsNothing);
  });

  testWidgets('percentages must reach 100', (tester) async {
    final app = await pumpApp(tester);
    app.router.go('/groups/group-office/new-expense');
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amount')), '100');
    await tester.enterText(find.widgetWithText(TextField, 'Ne için?'), 'Kahve');
    await tapText(tester, 'Yüzdeyle');
    await tester.enterText(find.byKey(const Key('input-mert')), '60');
    await tapText(tester, 'Harcamayı kaydet');
    expect(find.text('Yüzdelerin toplamı 100 olmalı, %40 eksik.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('input-deniz')), '40');
    await tester.pumpAndSettle();
    expect(find.text('40,00 ₺'), findsOneWidget);
  });

  testWidgets('a viewer sees no write actions', (tester) async {
    final app = await pumpApp(tester, user: 'zeynep');
    app.router.go('/groups/$trip');
    await tester.pumpAndSettle();
    expect(find.text('Harcama ekle'), findsNothing);
    app.router.go('/groups/$trip/members');
    await tester.pumpAndSettle();
    expect(find.text('Davet et'), findsNothing);
    expect(find.byType(PopupMenuButton<VoidCallback>), findsNothing);
  });

  testWidgets('an edited expense keeps its values', (tester) async {
    final app = await pumpApp(tester);
    final before = (await app.repository.ledgers())
        .firstWhere((ledger) => ledger.group.id == trip)
        .expenses
        .firstWhere((expense) => expense.mode == SplitMode.shares);
    app.router.go('/groups/$trip/expenses/${before.id}/edit');
    await tester.pumpAndSettle();
    await tapText(tester, 'Harcamayı kaydet');
    final after = (await app.repository.ledgers())
        .firstWhere((ledger) => ledger.group.id == trip)
        .expenses
        .firstWhere((expense) => expense.id == before.id);
    expect(after.shares.map((share) => share.baseShare), before.shares.map((share) => share.baseShare));
    expect(after.mode, SplitMode.shares);
  });

  // Overflow is reported as an exception, which fails the test.
  for (final brightness in Brightness.values) {
    testWidgets('every screen fits a small phone with large text, ${brightness.name}', (tester) async {
      final welcome = await pumpApp(
        tester,
        user: null,
        size: const Size(360, 640),
        textScale: 1.3,
        brightness: brightness,
      );
      for (final path in ['/welcome', '/welcome/login', '/welcome/register', '/welcome/forgot']) {
        welcome.router.go(path);
        await tester.pumpAndSettle();
      }
      welcome.repository.actAs('deniz');
      await tester.pumpAndSettle();
      final tour = (await welcome.repository.ledgers())
          .firstWhere((ledger) => ledger.group.id == trip)
          .expenses
          .firstWhere((expense) => expense.currency == 'EUR');
      for (final path in [
        '/',
        '/notifications',
        '/profile',
        '/profile/edit',
        '/profile/ibans',
        '/new-group',
        '/join',
        for (final group in [trip, 'group-home']) ...[
          '/groups/$group',
          '/groups/$group/settle',
          '/groups/$group/new-expense',
          '/groups/$group/members',
          '/groups/$group/invite',
          '/groups/$group/stats',
          '/groups/$group/budgets',
          '/groups/$group/settings',
          '/groups/$group/history',
        ],
        '/groups/$trip/expenses/${tour.id}',
        '/groups/$trip/expenses/${tour.id}/edit',
        '/groups/$trip/pay?from=deniz&to=mert&amount=100000',
        '/groups/missing',
      ]) {
        welcome.router.go(path);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: path);
        final scrollable = find.byType(Scrollable).hitTestable();
        if (scrollable.evaluate().isNotEmpty) {
          await tester.drag(scrollable.first, const Offset(0, -900), warnIfMissed: false);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$path, scrolled');
        }
      }
    });
  }
}
