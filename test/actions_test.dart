// Every save, delete and permission change, started from its button.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:splitpay/domain/models.dart';

import 'support.dart';

const trip = 'group-trip';
const office = 'group-office';

void main() {
  setUpAll(loadAppFonts);

  /// Opens [path] on top of the group list, tall enough to build whole forms.
  Future<TestApp> open(WidgetTester tester, String path, {String? user = 'deniz'}) async {
    final app = await pumpApp(tester, user: user, size: const Size(390, 2000));
    app.router.push(path).ignore();
    await tester.pumpAndSettle();
    return app;
  }

  Future<Ledger?> ledger(TestApp app, String id) async =>
      (await app.repository.ledgers()).where((ledger) => ledger.group.id == id).firstOrNull;

  Future<void> type(WidgetTester tester, String label, String text) =>
      tester.enterText(find.widgetWithText(TextField, label), text);

  /// Taps [button], then [answer] in the dialog it opens. The button spins until the dialog is
  /// answered, so the screen does not settle in between.
  Future<void> tapAndAnswer(WidgetTester tester, String button, String answer) async {
    await tester.tap(find.text(button));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(answer).last);
    await tester.pumpAndSettle();
  }

  group('session', () {
    testWidgets('sign up and sign out', (tester) async {
      final app = await open(tester, '/welcome/register', user: null);
      await tapText(tester, 'Hesap oluştur');
      expect(find.text('Adını yaz.'), findsOneWidget);
      await type(tester, 'Ad soyad', ' Selin Ak ');
      await type(tester, 'E-posta', 'selin@example.com');
      await type(tester, 'Şifre', 'short');
      await tapText(tester, 'Hesap oluştur');
      expect(find.text('Şifre en az 8 karakter olmalı.'), findsOneWidget);
      expect(app.repository.currentUserId, isNull);

      await type(tester, 'Şifre', 'long-enough');
      await tapText(tester, 'Hesap oluştur');
      expect((await app.repository.profile()).name, 'Selin Ak');
      await tapText(tester, 'Profil');
      await tapText(tester, 'Çıkış yap');
      expect(app.repository.currentUserId, isNull);
      expect(find.text('Giriş yap'), findsOneWidget);
    });

    testWidgets('reset the password with a code', (tester) async {
      final app = await open(tester, '/welcome/forgot', user: null);
      await type(tester, 'E-posta', 'deniz@example.com');
      await tapText(tester, 'Kod gönder');
      expect(find.textContaining('Bu adresle bir hesap varsa'), findsOneWidget);
      await type(tester, 'Koddaki rakamlar', '123');
      await type(tester, 'Yeni şifre', 'long-enough');
      await tapText(tester, 'Şifreyi değiştir');
      expect(find.text('E-postadaki kodu yaz.'), findsOneWidget);
      await type(tester, 'Koddaki rakamlar', '123456');
      await tapText(tester, 'Şifreyi değiştir');
      expect(app.repository.currentUserId, 'deniz');
      expect(find.text('Kaş tatili'), findsOneWidget);
    });
  });

  group('group settings', () {
    testWidgets('rename', (tester) async {
      final app = await open(tester, '/groups/$trip/settings');
      await type(tester, 'Grup adı', ' ');
      await tapText(tester, 'Değişiklikleri kaydet');
      expect(find.text('Gruba bir ad ver.'), findsOneWidget);
      await type(tester, 'Grup adı', 'Kalkan');
      await tapText(tester, 'Gezi');
      await tapText(tester, 'Değişiklikleri kaydet');
      final group = (await ledger(app, trip))!.group;
      expect((group.name, group.icon), ('Kalkan', 'trip'));
    });

    testWidgets('delete only after confirming', (tester) async {
      final app = await open(tester, '/groups/$trip/settings');
      await tapAndAnswer(tester, 'Grubu sil', 'Vazgeç');
      expect(await ledger(app, trip), isNotNull);
      await tapAndAnswer(tester, 'Grubu sil', 'Grubu sil');
      expect(await ledger(app, trip), isNull);
      expect(find.text('Kaş tatili'), findsNothing);
      expect(find.text('Bizim ev'), findsOneWidget);
    });

    testWidgets('leaving needs a closed account', (tester) async {
      final app = await open(tester, '/groups/$trip/settings', user: 'elif');
      expect(find.text('Grubu sil'), findsNothing);
      await tapAndAnswer(tester, 'Gruptan ayrıl', 'Gruptan ayrıl');
      expect(find.textContaining('Hesap kapanmadan'), findsOneWidget);
      expect(await ledger(app, trip), isNotNull);
    });

    testWidgets('leave', (tester) async {
      // Zeynep only watches, so her account is always closed.
      final app = await open(tester, '/groups/$trip/settings', user: 'zeynep');
      await tapAndAnswer(tester, 'Gruptan ayrıl', 'Gruptan ayrıl');
      expect(await ledger(app, trip), isNull);
      expect(find.text('Grup ayarları'), findsNothing);
    });
  });

  group('members', () {
    Future<void> choose(WidgetTester tester, String name, String action) async {
      await tester.tap(find.byTooltip('$name için işlemler'));
      await tester.pumpAndSettle();
      await tapText(tester, action);
    }

    testWidgets('change a role and hand over the group', (tester) async {
      final app = await open(tester, '/groups/$trip/members');
      await choose(tester, 'Elif Demir', 'Yönetici yap');
      expect((await ledger(app, trip))!.member('elif').role, GroupRole.admin);
      await choose(tester, 'Elif Demir', 'Sahipliği devret');
      await tapText(tester, 'Vazgeç');
      expect((await ledger(app, trip))!.member('deniz').role, GroupRole.owner);
      await choose(tester, 'Elif Demir', 'Sahipliği devret');
      await tapText(tester, 'Sahipliği devret');
      final after = (await ledger(app, trip))!;
      expect((after.member('elif').role, after.member('deniz').role), (GroupRole.owner, GroupRole.admin));
    });

    testWidgets('remove', (tester) async {
      final app = await open(tester, '/groups/$trip/members');
      await choose(tester, 'Can Öztürk', 'Gruptan çıkar');
      await tapText(tester, 'Gruptan çıkar');
      expect(find.textContaining('Hesap kapanmadan'), findsOneWidget);
      await choose(tester, 'Zeynep Kaya', 'Gruptan çıkar');
      await tapText(tester, 'Gruptan çıkar');
      final after = (await ledger(app, trip))!;
      expect((after.member('can').active, after.member('zeynep').active), (true, false));
    });

    testWidgets('add by name', (tester) async {
      final app = await open(tester, '/groups/$trip/members');
      await tapText(tester, 'Adıyla kişi ekle');
      await tester.enterText(find.byKey(const Key('person-name')), 'Veli');
      await tapText(tester, 'Ekle');
      expect((await ledger(app, trip))!.members.where((member) => member.name == 'Veli'), hasLength(1));
      expect(find.text('Veli'), findsOneWidget);
    });

    testWidgets('invite with a role', (tester) async {
      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));

      final app = await open(tester, '/groups/$office/invite');
      await tapText(tester, 'Davet kodu oluştur');
      expect(find.text('Bu işlem için yetkin yok.'), findsOneWidget);

      app.repository.actAs('mert');
      await tester.pumpAndSettle();
      await tapText(tester, 'İzleyici');
      await tapText(tester, 'Davet kodu oluştur');
      await tapText(tester, 'Daveti kopyala');
      app.repository.actAs('elif');
      await app.repository.acceptInvite(copied!.split(' ').last);
      expect((await ledger(app, office))!.member('elif').role, GroupRole.viewer);
    });
  });

  group('expense', () {
    Future<(TestApp, String)> openTour(WidgetTester tester, {String user = 'deniz'}) async {
      final app = await open(tester, '/groups/$trip', user: user);
      final tour = (await ledger(app, trip))!.expenses.firstWhere((expense) => expense.currency == 'EUR');
      await tapText(tester, tour.title);
      return (app, tour.id);
    }

    testWidgets('comment', (tester) async {
      final (app, id) = await openTour(tester);
      final before = (await app.repository.comments(id)).length;
      await type(tester, 'Yorum yaz', '  ');
      await tapText(tester, 'Yorumu gönder');
      expect(await app.repository.comments(id), hasLength(before));
      await type(tester, 'Yorum yaz', 'Harikaydı');
      await tapText(tester, 'Yorumu gönder');
      expect(find.widgetWithText(ListTile, 'Harikaydı'), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    });

    testWidgets('a viewer only reads', (tester) async {
      await openTour(tester, user: 'zeynep');
      expect(find.text('Fotoğrafları gruba attım.'), findsOneWidget);
      expect(find.text('Yorum yaz'), findsNothing);
      expect(find.text('Fiş ekle'), findsNothing);
      expect(find.byTooltip('Harcamayı düzenle'), findsNothing);
      expect(find.byTooltip('Harcamayı sil'), findsNothing);
    });

    testWidgets('delete only after confirming', (tester) async {
      final (app, id) = await openTour(tester);
      Future<bool> exists() async => (await ledger(app, trip))!.expenses.any((expense) => expense.id == id);
      await tester.tap(find.byTooltip('Harcamayı sil'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Vazgeç');
      expect(await exists(), isTrue);
      await tester.tap(find.byTooltip('Harcamayı sil'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Harcamayı sil');
      expect(await exists(), isFalse);
      expect(find.text('Harcama silindi.'), findsOneWidget);
      expect(find.text('Harcamalar'), findsOneWidget);
    });

    testWidgets('receipt photo', (tester) async {
      const picker = MethodChannel('plugins.flutter.io/image_picker');
      final messenger = tester.binding.defaultBinaryMessenger;
      var allowed = false;
      messenger.setMockMethodCallHandler(picker, (_) async {
        if (!allowed) throw PlatformException(code: 'photo_access_denied');
        return 'docs/icon.png';
      });
      addTearDown(() => messenger.setMockMethodCallHandler(picker, null));

      final (app, id) = await openTour(tester);
      await tapAndAnswer(tester, 'Fiş ekle', 'Galeriden seç');
      expect(find.textContaining('kamera ve galeri iznini aç'), findsOneWidget);

      allowed = true;
      await tester.tap(find.text('Fiş ekle'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Galeriden seç'));
      List<String> receipts = const [];
      // Reading the photo is real I/O, which the test clock does not wait for.
      for (var attempt = 0; attempt < 50 && receipts.isEmpty; attempt++) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        receipts = (await ledger(app, trip))!.expenses.firstWhere((expense) => expense.id == id).receipts;
      }
      expect(await app.repository.receipt(receipts.single), File('docs/icon.png').readAsBytesSync());
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Fişi büyüt'));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
    });
  });

  testWidgets('edit the profile', (tester) async {
    final app = await open(tester, '/profile/edit');
    await type(tester, 'Ad soyad', '');
    await tapText(tester, 'Profili kaydet');
    expect(find.text('Adını yaz.'), findsOneWidget);
    await type(tester, 'Ad soyad', 'Deniz A.');
    await tester.tap(find.byTooltip('Renk 4'));
    await tapText(tester, 'Profili kaydet');
    final profile = await app.repository.profile();
    expect((profile.name, profile.color), ('Deniz A.', 3));
  });

  testWidgets('add and delete an IBAN', (tester) async {
    final app = await open(tester, '/profile/ibans');
    Future<List<String>> ibans() async => [
      for (final method in await app.repository.paymentMethods('deniz')) method.label,
    ];
    await type(tester, 'Hesap adı', 'Ortak');
    await type(tester, 'IBAN', 'TR33 0006 1005 1978 6457 8413 27');
    await tapText(tester, 'IBAN ekle');
    expect(find.textContaining('IBAN hatalı görünüyor'), findsOneWidget);
    expect(await ibans(), ['Maaş hesabı']);
    await type(tester, 'IBAN', 'tr33 0006 1005 1978 6457 8413 26');
    await tapText(tester, 'IBAN ekle');
    expect(await ibans(), ['Maaş hesabı', 'Ortak']);
    await tester.tap(find.byTooltip('Maaş hesabı hesabını sil'));
    await tester.pumpAndSettle();
    await tapText(tester, 'IBAN’ı sil');
    expect(await ibans(), ['Ortak']);
  });

  testWidgets('set, change and clear budgets', (tester) async {
    final app = await open(tester, '/groups/group-home/budgets');
    await type(tester, 'Yemek', '1500,50');
    await type(tester, 'Market', '7000');
    await type(tester, 'Faturalar', '');
    await tapText(tester, 'Bütçeleri kaydet');
    expect((await ledger(app, 'group-home'))!.budgets, {'food': 150050, 'groceries': 700000});
  });
}
