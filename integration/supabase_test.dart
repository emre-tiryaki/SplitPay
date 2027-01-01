// Runs the app's data layer against a local Supabase, see README.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:splitpay/data/repository.dart';
import 'package:splitpay/data/supabase_repository.dart';
import 'package:splitpay/domain/balances.dart';
import 'package:splitpay/domain/models.dart';

import 'support.dart';

Matcher refuses(String code) => throwsA(isA<AppException>().having((error) => error.code, 'code', code));

void main() {
  late SupabaseRepository ayse;
  late SupabaseRepository burak;
  late String groupId;

  setUpAll(() async {
    ayse = await register('Ayse');
    burak = await register('Burak');
    groupId = await ayse.createGroup('Ev', 'home', 'TRY');
    await burak.acceptInvite(await ayse.createInvite(groupId, GroupRole.member));
  });

  Future<Ledger> ledger(SupabaseRepository repository) async => (await repository.ledgers()).single;

  ExpenseDraft draft(String title) => ExpenseDraft(
    groupId: groupId,
    title: title,
    categoryId: 'food',
    amount: 10001,
    currency: 'TRY',
    mode: SplitMode.equal,
    note: 'not',
    spentOn: DateTime.now(),
    paidBy: ayse.currentUserId!,
    shares: [
      (userId: ayse.currentUserId!, weight: 1, share: 5001),
      (userId: burak.currentUserId!, weight: 1, share: 5000),
    ],
  );

  test('expense, payment and approval', () async {
    final id = await ayse.saveExpense(draft('Yemek'));
    var shared = await ledger(burak);
    expect(shared.members.map((member) => member.name), ['Ayse', 'Burak']);
    expect(shared.member(burak.currentUserId!).role, GroupRole.member);
    expect(shared.expenses.single.baseAmount, 10001);
    expect(shared.expenses.single.baseShareOf(burak.currentUserId!), 5000);

    await expectLater(burak.deleteExpense(id), refuses('not_allowed'));
    await expectLater(burak.updateGroup(groupId, 'x', 'home'), refuses('not_allowed'));
    await expectLater(burak.deleteGroup(groupId), refuses('not_allowed'));
    await expectLater(burak.setBudget(groupId, 'food', 100), refuses('not_allowed'));
    await expectLater(burak.removeMember(groupId, burak.currentUserId!), refuses('balance_not_zero'));

    await burak.recordSettlement(groupId, from: burak.currentUserId!, to: ayse.currentUserId!, amount: 5000);
    shared = await ledger(ayse);
    expect(netBalances(shared)[burak.currentUserId!], -5000);
    await ayse.decideSettlement(shared.settlements.single.id, accept: true);
    expect(netBalances(await ledger(burak)).values, everyElement(0));

    final saved = await ayse.saveExpense(draft('Akşam yemeği'), id: id);
    expect(saved, id);
    expect((await ledger(burak)).expenses.single.title, 'Akşam yemeği');
  });

  test('comments, receipts, budgets and events', () async {
    final id = await ayse.saveExpense(draft('Market'));
    await burak.addComment(id, 'Süt de alınmış mı?');
    expect((await ayse.comments(id)).single.body, 'Süt de alınmış mı?');

    final photo = Uint8List.fromList(List.generate(64, (index) => index));
    await expectLater(burak.addReceipt(groupId, id, photo, 'image/jpeg'), refuses('not_allowed'));
    await ayse.addReceipt(groupId, id, photo, 'image/jpeg');
    final expense = (await ledger(burak)).expenses.firstWhere((expense) => expense.id == id);
    expect(await burak.receipt(expense.receipts.single), photo);

    await ayse.setBudget(groupId, 'food', 500000);
    await ayse.setBudget(groupId, 'food', 600000);
    expect((await ledger(burak)).budgets, {'food': 600000});
    await ayse.setBudget(groupId, 'food', null);
    expect((await ledger(burak)).budgets, isEmpty);

    final notification = (await ayse.notifications()).first;
    expect(notification.kind, EventKind.commentAdded);
    expect(notification.actorName, 'Burak');
    expect(notification.unread, isTrue);
    await ayse.markNotificationsRead();
    expect((await ayse.notifications()).where((event) => event.unread), isEmpty);
    expect((await burak.history(groupId)).map((event) => event.kind), contains(EventKind.memberJoined));
  });

  test('people without an account', () async {
    final id = await ayse.createGroup('Piknik', 'party', 'TRY', guests: ['Ali']);
    Future<Ledger> picnic() async => (await ayse.ledgers()).firstWhere((ledger) => ledger.group.id == id);
    final ali = (await picnic()).members.firstWhere((member) => member.isGuest);
    expect(ali.name, 'Ali');
    final veli = await ayse.addGuest(id, 'Veli');
    await expectLater(ayse.addGuest(id, 'veli'), refuses('name_taken'));
    await ayse.renameGuest(id, veli, 'Veli K.');
    expect((await picnic()).member(veli).name, 'Veli K.');

    await ayse.saveExpense(
      ExpenseDraft(
        groupId: id,
        title: 'Mangal',
        categoryId: 'food',
        amount: 300,
        currency: 'TRY',
        mode: SplitMode.equal,
        note: '',
        spentOn: DateTime.now(),
        paidBy: ali.userId,
        shares: [(userId: veli, weight: 1, share: 300)],
      ),
    );
    await ayse.recordSettlement(id, from: veli, to: ali.userId, amount: 300);
    expect(netBalances(await picnic()).values, everyElement(0));
    await ayse.deleteGroup(id);
    expect((await ayse.ledgers()).where((ledger) => ledger.group.id == id), isEmpty);
  });

  test('profile and IBAN', () async {
    await burak.updateProfile('Burak Can', 3);
    expect((await burak.profile()).name, 'Burak Can');
    await burak.addPaymentMethod('Hesap', 'TR330006100519786457841326');
    final visible = await ayse.paymentMethods(burak.currentUserId!);
    expect(visible.single.label, 'Hesap');
    await burak.deletePaymentMethod(visible.single.id);
    expect(await ayse.paymentMethods(burak.currentUserId!), isEmpty);
  });

  test('a change on one device reaches the other', () async {
    // Give both realtime subscriptions time to join.
    await Future<void>.delayed(const Duration(seconds: 5));
    final arrived = burak.changes.first.timeout(const Duration(seconds: 20));
    await ayse.saveExpense(draft('Canlı'));
    await arrived;
  });

  test('someone outside the group sees nothing', () async {
    final outsider = await register('Cem');
    expect(await outsider.ledgers(), isEmpty);
    await expectLater(outsider.saveExpense(draft('x')), refuses('not_allowed'));
    await expectLater(outsider.acceptInvite('NOPE0000'), refuses('invite_invalid'));
  });

  test('sign in and password reset', () async {
    final device = openRepository();
    await expectLater(device.signIn(emailOf('Ayse'), 'wrong-password'), refuses('invalid_credentials'));

    await device.requestPasswordCode(emailOf('Ayse'));
    final code = await _codeFromMailbox(emailOf('Ayse'));
    await expectLater(
      device.resetPassword(emailOf('Ayse'), '000000', 'new-password-1'),
      refuses('otp_expired'),
    );
    await device.resetPassword(emailOf('Ayse'), code, 'new-password-1');

    final other = openRepository();
    await other.signIn(emailOf('Ayse'), 'new-password-1');
    expect(await other.ledgers(), hasLength(1));
    await other.signOut();
    expect(other.currentUserId, isNull);
  });
}

/// Reads the code from the local stack's mail catcher.
Future<String> _codeFromMailbox(String address) async {
  final client = HttpClient();
  Future<Map<String, dynamic>> get(String path) async {
    final response = await (await client.getUrl(Uri.parse('http://127.0.0.1:54324$path'))).close();
    return jsonDecode(await response.transform(utf8.decoder).join()) as Map<String, dynamic>;
  }

  try {
    for (var attempt = 0; attempt < 20; attempt++) {
      final found = await get('/api/v1/search?query=${Uri.encodeQueryComponent('to:"$address"')}');
      if ((found['messages'] as List).firstOrNull case {'ID': final String id}) {
        final body = (await get('/api/v1/message/$id'))['HTML'] as String;
        return RegExp(r'\b\d{6}\b').firstMatch(body.replaceAll(RegExp(r'style="[^"]*"'), ''))![0]!;
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
  } finally {
    client.close();
  }
  throw StateError('No mail arrived for $address');
}
