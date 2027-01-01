import 'package:flutter_test/flutter_test.dart';
import 'package:splitpay/data/repository.dart';
import 'package:splitpay/domain/balances.dart';
import 'package:splitpay/domain/models.dart';

import 'fake_repository.dart';
import 'support.dart';

const trip = 'group-trip';

void main() {
  late FakeRepository repository;

  setUp(() async {
    repository = await FakeRepository.create(now: () => testNow);
    repository.actAs('deniz');
  });

  Future<Ledger> ledger() async =>
      (await repository.ledgers()).firstWhere((ledger) => ledger.group.id == trip);

  ExpenseDraft draft({
    String paidBy = 'deniz',
    int amount = 300,
    String currency = 'TRY',
    List<(String, int)> shares = const [('deniz', 100), ('mert', 100), ('elif', 100)],
    DateTime? spentOn,
  }) => ExpenseDraft(
    groupId: trip,
    title: 'Test',
    categoryId: 'food',
    amount: amount,
    currency: currency,
    mode: SplitMode.equal,
    note: '',
    spentOn: spentOn ?? testNow,
    paidBy: paidBy,
    shares: [for (final (userId, share) in shares) (userId: userId, weight: 1, share: share)],
  );

  Matcher refuses(String code) => throwsA(isA<AppException>().having((error) => error.code, 'code', code));

  test('balances always sum to zero', () async {
    for (final ledger in await repository.ledgers()) {
      expect(netBalances(ledger).values.fold(0, (a, b) => a + b), 0, reason: ledger.group.name);
    }
  });

  test('roles limit who can write', () async {
    final others = (await ledger()).expenses.firstWhere((expense) => expense.createdBy == 'mert');

    repository.actAs('elif');
    await expectLater(repository.deleteExpense(others.id), refuses('not_allowed'));
    await expectLater(repository.saveExpense(draft(), id: others.id), refuses('not_allowed'));
    await expectLater(repository.createInvite(trip, GroupRole.member), refuses('not_allowed'));
    await expectLater(repository.setBudget(trip, 'food', 100), refuses('not_allowed'));
    await repository.saveExpense(draft(paidBy: 'elif'));

    repository.actAs('zeynep');
    await expectLater(repository.saveExpense(draft()), refuses('not_allowed'));
    await expectLater(repository.addComment(others.id, 'x'), refuses('not_allowed'));

    repository.actAs('mert');
    await expectLater(repository.setRole(trip, 'elif', GroupRole.admin), refuses('not_allowed'));
    await expectLater(repository.setRole(trip, 'deniz', GroupRole.member), refuses('not_allowed'));
    await expectLater(repository.deleteGroup(trip), refuses('not_allowed'));
    await repository.deleteExpense(others.id);
  });

  test('expenses are validated', () async {
    await expectLater(repository.saveExpense(draft(amount: 301)), refuses('split_mismatch'));
    await expectLater(repository.saveExpense(draft(paidBy: 'stranger')), refuses('not_a_member'));
    await expectLater(
      repository.saveExpense(draft(spentOn: DateTime(2027, 1, 5))),
      refuses('date_in_future'),
    );
  });

  test('a foreign expense is converted without losing a cent', () async {
    final id = await repository.saveExpense(
      draft(currency: 'EUR', amount: 1001, shares: [('deniz', 334), ('mert', 334), ('elif', 333)]),
    );
    final expense = (await ledger()).expenses.firstWhere((expense) => expense.id == id);
    expect(expense.baseAmount, 50050);
    expect(expense.shares.fold(0, (sum, share) => sum + share.baseShare), 50050);
  });

  test('only a confirmed payment changes balances', () async {
    int balanceOf(Ledger ledger, String userId) => netBalances(ledger)[userId]!;
    final before = await ledger();
    final pending = before.settlements.single;
    expect(pending.status, SettlementStatus.pending);

    repository.actAs('can');
    await expectLater(repository.decideSettlement(pending.id, accept: true), refuses('not_allowed'));
    await expectLater(repository.removeMember(trip, 'can'), refuses('balance_not_zero'));

    repository.actAs('deniz');
    await repository.decideSettlement(pending.id, accept: true);
    final after = await ledger();
    expect(balanceOf(after, 'can'), balanceOf(before, 'can') + pending.amount);
    expect(balanceOf(after, 'deniz'), balanceOf(before, 'deniz') - pending.amount);
    await expectLater(repository.decideSettlement(pending.id, accept: false), refuses('already_decided'));
  });

  test('an invite brings a former member back', () async {
    final code = await repository.createInvite(trip, GroupRole.member);
    repository.actAs('zeynep');
    await repository.removeMember(trip, 'zeynep');
    expect((await repository.ledgers()).where((ledger) => ledger.group.id == trip), isEmpty);
    await expectLater(repository.acceptInvite('NOPE0000'), refuses('invite_invalid'));
    await repository.acceptInvite(code.toLowerCase());
    expect((await ledger()).member('zeynep').role, GroupRole.member);
  });

  test('ownership can be handed over', () async {
    await expectLater(repository.removeMember(trip, 'deniz'), refuses('owner_cannot_leave'));
    await repository.setRole(trip, 'mert', GroupRole.owner);
    expect((await ledger()).member('deniz').role, GroupRole.admin);
    expect((await ledger()).member('mert').role, GroupRole.owner);
  });

  test('people without an account join by name', () async {
    repository.actAs('elif');
    final id = await repository.addGuest(trip, ' Oya ');
    expect((await ledger()).member(id).name, 'Oya');
    expect((await ledger()).member(id).isGuest, isTrue);
    await expectLater(repository.addGuest(trip, 'OYA'), refuses('name_taken'));
    await expectLater(repository.renameGuest(trip, id, 'x'), refuses('not_allowed'));
    await expectLater(
      repository.createGroup('x', 'group', 'TRY', guests: ['Ece', 'ece']),
      refuses('name_taken'),
    );

    repository.actAs('zeynep');
    await expectLater(repository.addGuest(trip, 'x'), refuses('not_allowed'));

    repository.actAs('deniz');
    await expectLater(repository.setRole(trip, id, GroupRole.owner), refuses('not_allowed'));
    await expectLater(repository.renameGuest(trip, 'mert', 'x'), refuses('not_allowed'));
    await expectLater(repository.renameGuest(trip, id, 'ali'), refuses('name_taken'));
    await repository.renameGuest(trip, id, 'Oya K.');
    await repository.removeMember(trip, id);
    await repository.addGuest(trip, 'Oya K.');
    await expectLater(
      repository.createGroup('x', 'group', 'TRY', guests: ['Işıl', 'IŞIL']),
      refuses('name_taken'),
    );
    await expectLater(
      repository.createGroup('x', 'group', 'TRY', guests: ['İpek', 'ipek']),
      refuses('name_taken'),
    );
  });

  test('a person without an account who left comes back as the same person', () async {
    final id = await repository.addGuest(trip, 'Işıl');
    final cake = ExpenseDraft(
      groupId: trip,
      title: 'Kek',
      categoryId: 'food',
      amount: 100,
      currency: 'TRY',
      mode: SplitMode.equal,
      note: '',
      spentOn: DateTime(2026, 7, 1),
      paidBy: 'deniz',
      shares: [(userId: id, weight: 1, share: 100)],
    );
    final expense = await repository.saveExpense(cake);
    await repository.recordSettlement(trip, from: id, to: 'deniz', amount: 100);
    await repository.removeMember(trip, id);
    await expectLater(repository.saveExpense(cake, id: expense), refuses('member_left'));
    expect(await repository.addGuest(trip, 'IŞIL'), id);
    await repository.saveExpense(cake, id: expense);
  });

  test('others record the payments of people without an account', () async {
    final [a, b] = [await repository.addGuest(trip, 'A'), await repository.addGuest(trip, 'B')];
    Future<SettlementStatus> pay(String from, String to) async {
      await repository.recordSettlement(trip, from: from, to: to, amount: 10);
      return (await ledger()).settlements
          .firstWhere((settlement) => settlement.from == from && settlement.to == to)
          .status;
    }

    expect(await pay('deniz', a), SettlementStatus.confirmed);
    expect(await pay(a, 'deniz'), SettlementStatus.confirmed);
    expect(await pay(a, b), SettlementStatus.confirmed);
    expect(await pay(a, 'mert'), SettlementStatus.pending);
    await expectLater(pay('elif', a), refuses('not_allowed'));

    final pending = (await ledger()).settlements.firstWhere((settlement) => settlement.to == 'mert');
    await expectLater(repository.decideSettlement(pending.id, accept: true), refuses('not_allowed'));
    repository.actAs('mert');
    await repository.decideSettlement(pending.id, accept: false);
    repository.actAs('deniz');
    final decision = (await repository.notifications()).first;
    expect(decision.kind, EventKind.settlementRejected);
    expect(decision.subject, 'A → Mert Yalçın');
  });

  test('notifications reach the people involved, not the actor', () async {
    await repository.markNotificationsRead();
    await repository.saveExpense(draft());
    expect((await repository.notifications()).where((event) => event.unread), isEmpty);
    repository.actAs('mert');
    final latest = (await repository.notifications()).first;
    expect(latest.kind, EventKind.expenseAdded);
    expect(latest.unread, isTrue);
  });
}
