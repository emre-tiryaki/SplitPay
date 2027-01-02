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

  testWidgets('signing in opens the groups', (tester) async {
    await pumpApp(tester, user: null);
    await tapText(tester, 'Giriş yap');
    await tester.enterText(find.widgetWithText(TextFormField, 'E-posta'), 'deniz@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Şifre'), 'secret-password');
    await tapText(tester, 'Giriş yap');
    expect(find.text('Kaş tatili'), findsOneWidget);
  });

  testWidgets('split a bill with people who have no account', (tester) async {
    // Tall enough to build the whole form.
    final app = await pumpApp(tester, size: const Size(390, 2000));
    app.router.go('/new-group');
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Grup adı'), 'Piknik');
    final guest = find.widgetWithText(TextField, 'Kişinin adı');
    await tester.enterText(guest, 'Ayşe');
    await tester.tap(find.byTooltip('Listeye ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(guest, 'ayşe');
    await tapText(tester, 'Grubu kur');
    expect(find.text('ayşe zaten listede.'), findsOneWidget);
    // Typed but not added: still part of the group.
    await tester.enterText(guest, 'Burak');
    await tapText(tester, 'Grubu kur');

    await tapText(tester, 'Harcama ekle');
    await tester.enterText(find.byKey(const Key('amount')), '400');
    await tester.enterText(find.widgetWithText(TextField, 'Ne için?'), 'Mangal');
    await tapText(tester, 'Kişi ekle');
    await tester.enterText(find.byKey(const Key('person-name')), 'Cem');
    await tapText(tester, 'Ekle');
    expect(find.text('100,00 ₺'), findsNWidgets(4));
    await tapText(tester, 'Harcamayı kaydet');

    Future<Map<String, int>> balances() async {
      final ledger = (await app.repository.ledgers()).firstWhere((ledger) => ledger.group.name == 'Piknik');
      return {
        for (final MapEntry(:key, :value) in netBalances(ledger).entries) ledger.member(key).name: value,
      };
    }

    expect(await balances(), {'Deniz Aksoy': 30000, 'Ayşe': -10000, 'Burak': -10000, 'Cem': -10000});

    await tapText(tester, 'Kim kime ödeyecek?');
    await tapText(tester, 'Ödeme aldım: Ayşe');
    await tapText(tester, 'Ödemeyi kaydet');
    expect((await balances())['Ayşe'], 0);
  });

  testWidgets('a payment between two people without an account can be recorded', (tester) async {
    final app = await pumpApp(tester);
    final groupId = await app.repository.createGroup('Halı saha', 'sport', 'TRY', guests: ['Ali', 'Veli']);
    final [ali, veli] = (await app.repository.ledgers())
        .firstWhere((ledger) => ledger.group.id == groupId)
        .members
        .where((member) => member.isGuest)
        .map((member) => member.userId)
        .toList();
    await app.repository.saveExpense(
      ExpenseDraft(
        groupId: groupId,
        title: 'Saha',
        categoryId: 'fun',
        amount: 5000,
        currency: 'TRY',
        mode: SplitMode.equal,
        note: '',
        spentOn: testNow,
        paidBy: ali,
        shares: [(userId: veli, weight: 1, share: 5000)],
      ),
    );
    app.router.go('/groups/$groupId/settle');
    await tester.pumpAndSettle();
    await tapText(tester, 'Ödemeyi kaydet: Veli → Ali');
    expect(find.text('IBAN'), findsNothing);
    await tapText(tester, 'Ödemeyi kaydet');
    expect(find.text('Hesap kapalı'), findsOneWidget);
    app.router.go('/groups/$groupId/history');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('50,00 ₺ ödemeyi hesaba işledi: Veli → Ali', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('the answer to a payment says whose payment it was', (tester) async {
    final app = await pumpApp(tester);
    const trip = 'group-trip';
    final guest = await app.repository.addGuest(trip, 'Veli');
    for (final accept in [true, false]) {
      app.repository.actAs('deniz');
      await app.repository.recordSettlement(trip, from: guest, to: 'mert', amount: 5000);
      final pending = (await app.repository.ledgers())
          .firstWhere((ledger) => ledger.group.id == trip)
          .settlements
          .firstWhere(
            (settlement) => settlement.from == guest && settlement.status == SettlementStatus.pending,
          );
      app.repository.actAs('mert');
      await app.repository.decideSettlement(pending.id, accept: accept);
    }
    await tester.pumpAndSettle();
    app.router.go('/groups/$trip/history');
    await tester.pumpAndSettle();
    Finder line(String text) => find.textContaining('50,00 ₺ $text: Veli → Mert Yalçın', findRichText: true);
    expect(line('ödemeyi kaydetti'), findsNWidgets(2));
    expect(line('ödemeyi hesaba işledi'), findsOneWidget);
    expect(line('ödemeyi almadığını bildirdi'), findsOneWidget);
  });

  testWidgets('people who share a first name can be told apart when settling', (tester) async {
    final app = await pumpApp(tester, size: const Size(360, 1000), textScale: 1.3);
    final groupId = await app.repository.createGroup('Halı saha', 'sport', 'TRY', guests: ['Ali', 'Ali K.']);
    final members = (await app.repository.ledgers())
        .firstWhere((ledger) => ledger.group.id == groupId)
        .members;
    String id(String name) => members.firstWhere((member) => member.name == name).userId;
    await app.repository.saveExpense(
      ExpenseDraft(
        groupId: groupId,
        title: 'Saha',
        categoryId: 'fun',
        amount: 5000,
        currency: 'TRY',
        mode: SplitMode.equal,
        note: '',
        spentOn: testNow,
        paidBy: id('Ali'),
        shares: [(userId: id('Ali K.'), weight: 1, share: 5000)],
      ),
    );
    app.router.go('/groups/$groupId/settle');
    await tester.pumpAndSettle();
    expect(find.text('Ali K. → Ali'), findsOneWidget);
    await tapText(tester, 'Ödemeyi kaydet: Ali K. → Ali');
    await tapText(tester, 'Ödemeyi kaydet');
    expect(find.text('Hesap kapalı'), findsOneWidget);
    // Now in the payment history.
    expect(find.text('Ali K. → Ali'), findsOneWidget);
  });

  testWidgets('a person without an account can be renamed but gets no role', (tester) async {
    final app = await pumpApp(tester);
    app.router.go('/groups/$trip/members');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Ali için işlemler'));
    await tester.tap(find.byTooltip('Ali için işlemler'));
    await tester.pumpAndSettle();
    expect(find.text('Sahipliği devret'), findsNothing);
    expect(find.text('İzleyici yap'), findsNothing);
    await tapText(tester, 'Adı değiştir');
    await tester.enterText(find.byKey(const Key('person-name')), 'Ali K.');
    await tapText(tester, 'Kaydet');
    expect(find.text('Ali K.'), findsOneWidget);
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

  testWidgets('expenses are found by text, category and payer', (tester) async {
    final app = await pumpApp(tester, size: const Size(390, 2000));
    Future<void> add(String title, String category, String paidBy, {String note = ''}) =>
        app.repository.saveExpense(
          ExpenseDraft(
            groupId: 'group-office',
            title: title,
            categoryId: category,
            amount: 5000,
            currency: 'TRY',
            mode: SplitMode.equal,
            note: note,
            spentOn: testNow,
            paidBy: paidBy,
            shares: [(userId: 'deniz', weight: 1, share: 5000)],
          ),
        );
    await add('IŞIKLI TABELA', 'other', 'mert');
    await add('Kargo', 'other', 'deniz', note: 'ışıklı tabela için');
    await add('Simit', 'food', 'deniz');

    app.router.go('/groups/group-office');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Harcama ara'));
    await tester.pumpAndSettle();
    void expectFound(Set<String> titles) {
      for (final title in ['IŞIKLI TABELA', 'Kargo', 'Simit']) {
        expect(find.text(title), titles.contains(title) ? findsOneWidget : findsNothing, reason: title);
      }
    }

    Future<void> pick(String key, String option) async {
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      await tapText(tester, option);
    }

    expectFound({'IŞIKLI TABELA', 'Kargo', 'Simit'});
    await tester.enterText(find.byType(TextField), 'ışıklı');
    await tester.pumpAndSettle();
    expectFound({'IŞIKLI TABELA', 'Kargo'});
    await pick('payer', 'Mert Yalçın');
    expectFound({'IŞIKLI TABELA'});
    await pick('category', 'Yemek');
    expect(find.text('Eşleşen harcama yok'), findsOneWidget);
    await tapText(tester, 'Filtreleri temizle');
    expectFound({'IŞIKLI TABELA', 'Kargo', 'Simit'});
    await pick('category', 'Yemek');
    expectFound({'Simit'});
  });

  testWidgets('a viewer sees no write actions', (tester) async {
    final app = await pumpApp(tester, user: 'zeynep');
    app.router.go('/groups/$trip');
    await tester.pumpAndSettle();
    expect(find.text('Harcama ekle'), findsNothing);
    app.router.go('/groups/$trip/members');
    await tester.pumpAndSettle();
    expect(find.text('Davet et'), findsNothing);
    expect(find.text('Adıyla kişi ekle'), findsNothing);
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
          '/groups/$group/search',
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
