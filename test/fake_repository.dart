import 'dart:async';
import 'dart:typed_data';

import 'package:splitpay/domain/balances.dart';
import 'package:splitpay/domain/models.dart';
import 'package:splitpay/domain/split.dart';
import 'package:splitpay/data/repository.dart';

/// In-memory backend with sample data, for widget tests and screenshots.
///
/// Applies the same rules as `supabase/migrations`; when a rule changes there,
/// it changes here too.
class FakeRepository implements Repository {
  FakeRepository._(this._now);

  static Future<FakeRepository> create({DateTime Function() now = DateTime.now}) async {
    final repository = FakeRepository._(now);
    await repository._seed();
    repository._now = now;
    return repository;
  }

  /// Example rates in lira.
  static const _liraRates = {'TRY': 1.0, 'EUR': 50.0, 'USD': 43.0, 'GBP': 57.0, 'CHF': 53.0};

  DateTime Function() _now;
  final _authChanges = StreamController<String?>.broadcast();
  final _changes = StreamController<void>.broadcast();

  final _people = <String, ({String name, int color})>{};

  /// Ids in [_people] that have no account.
  final _guests = <String>{};
  final _groups = <String, Group>{};
  final _members = <String, List<Member>>{};
  final _expenses = <String, List<Expense>>{};
  final _settlements = <String, List<Settlement>>{};
  final _recordedBy = <String, String>{};
  final _budgets = <String, Map<String, int>>{};
  final _comments = <String, List<Comment>>{};
  final _receipts = <String, Uint8List>{};
  final _invites = <String, ({String groupId, GroupRole role})>{};
  final _methods = <String, List<PaymentMethod>>{};
  final _inbox = <String, List<AppEvent>>{};
  final _history = <String, List<AppEvent>>{};

  String? _userId;
  int _nextId = 0;

  @override
  String? get currentUserId => _userId;

  @override
  Stream<String?> get authChanges => _authChanges.stream;

  @override
  Stream<void> get changes => _changes.stream;

  /// Switches the acting person.
  void actAs(String? userId) {
    _userId = userId;
    _authChanges.add(userId);
  }

  /// Everyone in the sample data signs in as `<id>@example.com`, with any password.
  @override
  Future<void> signIn(String email, String password) async {
    final id = email.split('@').first;
    if (!_people.containsKey(id) || _guests.contains(id)) _refuse('invalid_credentials');
    actAs(id);
  }

  @override
  Future<bool> signUp(String name, String email, String password) async {
    final id = email.split('@').first;
    if (_people.containsKey(id)) _refuse('user_already_exists');
    _people[id] = (name: name, color: 0);
    actAs(id);
    return true;
  }

  @override
  Future<void> requestPasswordCode(String email) async {}

  @override
  Future<void> resetPassword(String email, String code, String newPassword) => signIn(email, newPassword);

  @override
  Future<void> signOut() async => actAs(null);

  // --- Rules -------------------------------------------------------------

  String _id(String prefix) => '$prefix-${_nextId++}';

  Never _refuse([String code = 'not_allowed']) => throw AppException(code);

  Member? _active(String groupId, String userId) =>
      _members[groupId]?.where((member) => member.userId == userId && member.active).firstOrNull;

  GroupRole _role(String groupId) => _active(groupId, _userId!)?.role ?? _refuse();

  void _requireManager(String groupId) {
    if (!_role(groupId).isManager) _refuse();
  }

  Ledger _ledger(String groupId) => Ledger(
    group: _groups[groupId]!,
    members: [
      for (final member in _members[groupId]!)
        Member(
          userId: member.userId,
          name: _people[member.userId]!.name,
          color: _people[member.userId]!.color,
          role: member.role,
          active: member.active,
          isGuest: _guests.contains(member.userId),
        ),
    ]..sort((a, b) => a.role.index.compareTo(b.role.index)),
    expenses: [..._expenses[groupId]!]..sort(Ledger.newestFirst),
    settlements: [..._settlements[groupId]!]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    budgets: Map.of(_budgets[groupId]!),
  );

  void _log(
    String groupId,
    EventKind kind, {
    String subject = '',
    int? amount,
    String? currency,
    Iterable<String> notify = const [],
  }) {
    final actor = _userId!;
    AppEvent event({required bool unread}) => AppEvent(
      id: _id('event'),
      groupId: groupId,
      groupName: _groups[groupId]!.name,
      actorId: actor,
      actorName: _people[actor]!.name,
      actorColor: _people[actor]!.color,
      kind: kind,
      createdAt: _now(),
      subject: subject,
      amount: amount,
      currency: currency,
      unread: unread,
    );
    _history[groupId]!.insert(0, event(unread: false));
    for (final userId in notify.toSet()) {
      if (userId == actor || _guests.contains(userId) || _active(groupId, userId) == null) continue;
      _inbox.putIfAbsent(userId, () => []).insert(0, event(unread: true));
    }
    _changes.add(null);
  }

  (String, Expense) _findExpense(String expenseId) {
    for (final entry in _expenses.entries) {
      for (final expense in entry.value) {
        if (expense.id == expenseId) return (entry.key, expense);
      }
    }
    _refuse();
  }

  void _requireNoFormerMember(String groupId, Iterable<String> userIds) {
    final former = _members[groupId]!
        .where((member) => !member.active)
        .map((member) => member.userId)
        .toSet();
    if (userIds.any(former.contains)) _refuse('member_left');
  }

  // --- Profile -----------------------------------------------------------

  @override
  Future<Profile> profile() async {
    final person = _people[_userId!]!;
    return Profile(id: _userId!, name: person.name, color: person.color, email: '$_userId@example.com');
  }

  @override
  Future<void> updateProfile(String name, int color) async {
    _people[_userId!] = (name: name, color: color);
    _changes.add(null);
  }

  @override
  Future<List<PaymentMethod>> paymentMethods(String userId) async => [...?_methods[userId]];

  @override
  Future<void> addPaymentMethod(String label, String iban) async {
    _methods.putIfAbsent(_userId!, () => []).add(PaymentMethod(id: _id('iban'), label: label, iban: iban));
    _changes.add(null);
  }

  @override
  Future<void> deletePaymentMethod(String id) async {
    _methods[_userId!]?.removeWhere((method) => method.id == id);
    _changes.add(null);
  }

  // --- Groups ------------------------------------------------------------

  @override
  Future<List<Ledger>> ledgers() async => [
    for (final groupId in _groups.keys.toList().reversed)
      if (_active(groupId, _userId!) != null) _ledger(groupId),
  ];

  @override
  Future<String> createGroup(
    String name,
    String icon,
    String currency, {
    List<String> guests = const [],
  }) async {
    final id = _id('group');
    _addGroup(Group(id: id, name: name, icon: icon, currency: currency), {_userId!: GroupRole.owner});
    try {
      for (final guest in guests) {
        _insertGuest(id, guest);
      }
    } on AppException {
      _groups.remove(id);
      rethrow;
    }
    _log(id, EventKind.groupCreated, subject: name);
    return id;
  }

  void _addGroup(Group group, Map<String, GroupRole> roles) {
    _groups[group.id] = group;
    _members[group.id] = [
      for (final MapEntry(:key, :value) in roles.entries)
        Member(userId: key, name: '', color: 0, role: value),
    ];
    _expenses[group.id] = [];
    _settlements[group.id] = [];
    _budgets[group.id] = {};
    _history[group.id] = [];
  }

  @override
  Future<void> updateGroup(String groupId, String name, String icon) async {
    _requireManager(groupId);
    _groups[groupId] = Group(id: groupId, name: name, icon: icon, currency: _groups[groupId]!.currency);
    _changes.add(null);
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    if (_role(groupId) != GroupRole.owner) _refuse();
    _groups.remove(groupId);
    _changes.add(null);
  }

  @override
  Future<void> setBudget(String groupId, String categoryId, int? amount) async {
    _requireManager(groupId);
    amount == null ? _budgets[groupId]!.remove(categoryId) : _budgets[groupId]![categoryId] = amount;
    _changes.add(null);
  }

  @override
  Future<String> createInvite(String groupId, GroupRole role) async {
    _requireManager(groupId);
    if (role.isManager) _refuse();
    final code = 'DEMO${(_nextId++).toString().padLeft(4, '0')}';
    _invites[code] = (groupId: groupId, role: role);
    return code;
  }

  @override
  Future<String> acceptInvite(String code) async {
    final invite = _invites[code.trim().toUpperCase()] ?? _refuse('invite_invalid');
    if (_active(invite.groupId, _userId!) == null) {
      _members[invite.groupId]!
        ..removeWhere((member) => member.userId == _userId)
        ..add(Member(userId: _userId!, name: '', color: 0, role: invite.role));
      _log(
        invite.groupId,
        EventKind.memberJoined,
        notify: _members[invite.groupId]!.map((member) => member.userId),
      );
    }
    return invite.groupId;
  }

  void _requireFreeName(String groupId, String name, {String? except}) {
    final taken = _members[groupId]!.any(
      (member) =>
          member.active && member.userId != except && nameKey(_people[member.userId]!.name) == nameKey(name),
    );
    if (taken) _refuse('name_taken');
  }

  String _insertGuest(String groupId, String name) {
    _requireFreeName(groupId, name);
    // removeMember moves people to the end, so the last match left most recently.
    final former = _members[groupId]!
        .where(
          (member) =>
              !member.active &&
              _guests.contains(member.userId) &&
              nameKey(_people[member.userId]!.name) == nameKey(name),
        )
        .lastOrNull;
    if (former != null) {
      _replaceMember(groupId, former.userId);
      return former.userId;
    }
    final id = _id('guest');
    _people[id] = (name: name.trim(), color: _nextId % 8);
    _guests.add(id);
    _members[groupId]!.add(Member(userId: id, name: '', color: 0, role: GroupRole.member));
    return id;
  }

  @override
  Future<String> addGuest(String groupId, String name) async {
    if (!_role(groupId).canWrite) _refuse();
    final id = _insertGuest(groupId, name);
    _log(
      groupId,
      EventKind.memberJoined,
      subject: name.trim(),
      notify: _members[groupId]!.map((member) => member.userId),
    );
    return id;
  }

  @override
  Future<void> renameGuest(String groupId, String userId, String name) async {
    _requireManager(groupId);
    if (_active(groupId, userId) == null || !_guests.contains(userId)) _refuse();
    _requireFreeName(groupId, name, except: userId);
    _people[userId] = (name: name.trim(), color: _people[userId]!.color);
    _changes.add(null);
  }

  void _replaceMember(String groupId, String userId, {GroupRole? role, bool active = true}) {
    final members = _members[groupId]!;
    final index = members.indexWhere((member) => member.userId == userId);
    members[index] = Member(
      userId: userId,
      name: '',
      color: 0,
      role: role ?? members[index].role,
      active: active,
    );
  }

  @override
  Future<void> setRole(String groupId, String userId, GroupRole role) async {
    final target = _active(groupId, userId) ?? _refuse();
    if (userId == _userId || _guests.contains(userId) || !_role(groupId).canChangeRole(target.role, role)) {
      _refuse();
    }
    if (role == GroupRole.owner) _replaceMember(groupId, _userId!, role: GroupRole.admin);
    _replaceMember(groupId, userId, role: role);
    _log(groupId, EventKind.roleChanged, subject: _people[userId]!.name, notify: [userId]);
  }

  @override
  Future<void> removeMember(String groupId, String userId) async {
    final mine = _role(groupId);
    final target = _active(groupId, userId) ?? _refuse();
    if (target.role == GroupRole.owner) _refuse('owner_cannot_leave');
    if (userId != _userId && !mine.canRemove(target.role)) _refuse();
    if (netBalances(_ledger(groupId))[userId] != 0) _refuse('balance_not_zero');
    final hasPending = _settlements[groupId]!.any(
      (s) => s.status == SettlementStatus.pending && (s.from == userId || s.to == userId),
    );
    if (hasPending) _refuse('settlement_pending');
    _log(groupId, EventKind.memberLeft, subject: _people[userId]!.name, notify: [userId]);
    _replaceMember(groupId, userId, active: false);
    final members = _members[groupId]!;
    members.add(members.removeAt(members.indexWhere((member) => member.userId == userId)));
  }

  // --- Expenses ----------------------------------------------------------

  @override
  Future<double> rate(String base, String quote, DateTime date) async =>
      _liraRates[base]! / _liraRates[quote]!;

  @override
  Future<String> saveExpense(ExpenseDraft draft, {String? id}) async {
    final groupId = draft.groupId;
    if (!_role(groupId).canWrite) _refuse();
    final old = id == null ? null : _findExpense(id).$2;
    if (old != null) {
      if (!_ledger(groupId).canEdit(old, _userId!)) _refuse();
      _requireNoFormerMember(groupId, [old.paidBy, for (final share in old.shares) share.userId]);
    }
    final today = _now();
    if (draft.spentOn.isAfter(DateTime(today.year, today.month, today.day + 1))) _refuse('date_in_future');
    if (draft.shares.fold(0, (sum, share) => sum + share.share) != draft.amount) _refuse('split_mismatch');
    final involved = {draft.paidBy, for (final share in draft.shares) share.userId};
    if (involved.any((userId) => _active(groupId, userId) == null)) _refuse('not_a_member');

    final currency = _groups[groupId]!.currency;
    final keepsRate = old != null && old.currency == draft.currency && old.spentOn == draft.spentOn;
    final appliedRate = draft.currency == currency
        ? 1.0
        : keepsRate
        ? old.rate
        : await rate(draft.currency, currency, draft.spentOn);
    final baseAmount = (draft.amount * appliedRate).round();
    final baseShares = allocate(baseAmount, [for (final share in draft.shares) share.share]);

    final expense = Expense(
      id: id ?? _id('expense'),
      title: draft.title,
      categoryId: draft.categoryId,
      amount: draft.amount,
      currency: draft.currency,
      rate: appliedRate,
      baseAmount: baseAmount,
      mode: draft.mode,
      note: draft.note,
      spentOn: draft.spentOn,
      paidBy: draft.paidBy,
      createdBy: old?.createdBy ?? _userId!,
      createdAt: old?.createdAt ?? today,
      receipts: old?.receipts ?? const [],
      shares: [
        for (final (index, share) in draft.shares.indexed)
          Share(userId: share.userId, weight: share.weight, share: share.share, baseShare: baseShares[index]),
      ],
    );
    _expenses[groupId]!
      ..removeWhere((expense) => expense.id == id)
      ..add(expense);
    _log(
      groupId,
      old == null ? EventKind.expenseAdded : EventKind.expenseUpdated,
      subject: draft.title,
      amount: draft.amount,
      currency: draft.currency,
      notify: involved,
    );
    return expense.id;
  }

  @override
  Future<void> deleteExpense(String expenseId) async {
    final (groupId, expense) = _findExpense(expenseId);
    if (!_ledger(groupId).canEdit(expense, _userId!)) _refuse();
    final involved = [expense.paidBy, for (final share in expense.shares) share.userId];
    _requireNoFormerMember(groupId, involved);
    _expenses[groupId]!.remove(expense);
    _log(
      groupId,
      EventKind.expenseDeleted,
      subject: expense.title,
      amount: expense.amount,
      currency: expense.currency,
      notify: involved,
    );
  }

  @override
  Future<void> addReceipt(String groupId, String expenseId, Uint8List bytes, String mimeType) async {
    final (_, expense) = _findExpense(expenseId);
    if (!_ledger(groupId).canEdit(expense, _userId!)) _refuse();
    final path = _id('receipt');
    _receipts[path] = bytes;
    final expenses = _expenses[groupId]!;
    expenses[expenses.indexOf(expense)] = Expense(
      id: expense.id,
      title: expense.title,
      categoryId: expense.categoryId,
      amount: expense.amount,
      currency: expense.currency,
      rate: expense.rate,
      baseAmount: expense.baseAmount,
      mode: expense.mode,
      note: expense.note,
      spentOn: expense.spentOn,
      paidBy: expense.paidBy,
      createdBy: expense.createdBy,
      createdAt: expense.createdAt,
      shares: expense.shares,
      receipts: [...expense.receipts, path],
    );
    _changes.add(null);
  }

  @override
  Future<Uint8List> receipt(String path) async => _receipts[path]!;

  @override
  Future<List<Comment>> comments(String expenseId) async => [...?_comments[expenseId]];

  @override
  Future<void> addComment(String expenseId, String body) async {
    final (groupId, expense) = _findExpense(expenseId);
    if (!_role(groupId).canWrite) _refuse();
    final thread = _comments.putIfAbsent(expenseId, () => []);
    thread.add(Comment(id: _id('comment'), userId: _userId!, body: body, createdAt: _now()));
    _log(
      groupId,
      EventKind.commentAdded,
      subject: expense.title,
      notify: [expense.paidBy, expense.createdBy, for (final comment in thread) comment.userId],
    );
  }

  // --- Settlements -------------------------------------------------------

  String _paymentSubject(String from, String to) =>
      _guests.contains(from) || _guests.contains(to) ? '${_people[from]!.name} → ${_people[to]!.name}' : '';

  @override
  Future<void> recordSettlement(
    String groupId, {
    required String from,
    required String to,
    required int amount,
  }) async {
    if (!_role(groupId).canWrite || from == to) _refuse();
    if (_userId != from && _userId != to && !_guests.contains(from)) _refuse();
    if (_active(groupId, from) == null || _active(groupId, to) == null) _refuse('not_a_member');
    final confirmed = _userId == to || _guests.contains(to);
    final id = _id('settlement');
    _recordedBy[id] = _userId!;
    _settlements[groupId]!.add(
      Settlement(
        id: id,
        from: from,
        to: to,
        amount: amount,
        status: confirmed ? SettlementStatus.confirmed : SettlementStatus.pending,
        createdAt: _now(),
      ),
    );
    _log(
      groupId,
      confirmed ? EventKind.settlementConfirmed : EventKind.settlementRequested,
      subject: _paymentSubject(from, to),
      amount: amount,
      currency: _groups[groupId]!.currency,
      notify: [from, to],
    );
  }

  @override
  Future<void> decideSettlement(String settlementId, {required bool accept}) async {
    for (final MapEntry(key: groupId, value: settlements) in _settlements.entries) {
      final index = settlements.indexWhere((settlement) => settlement.id == settlementId);
      if (index < 0) continue;
      final old = settlements[index];
      if (old.to != _userId) _refuse();
      if (old.status != SettlementStatus.pending) _refuse('already_decided');
      settlements[index] = Settlement(
        id: old.id,
        from: old.from,
        to: old.to,
        amount: old.amount,
        status: accept ? SettlementStatus.confirmed : SettlementStatus.rejected,
        createdAt: old.createdAt,
      );
      _log(
        groupId,
        accept ? EventKind.settlementConfirmed : EventKind.settlementRejected,
        subject: _paymentSubject(old.from, old.to),
        amount: old.amount,
        currency: _groups[groupId]!.currency,
        notify: [old.from, _recordedBy[old.id]!],
      );
      return;
    }
    _refuse();
  }

  // --- Events ------------------------------------------------------------

  @override
  Future<List<AppEvent>> notifications() async => [...?_inbox[_userId]];

  @override
  Future<void> markNotificationsRead() async {
    _inbox[_userId!] = [for (final event in _inbox[_userId!] ?? const <AppEvent>[]) _read(event)];
    _changes.add(null);
  }

  static AppEvent _read(AppEvent event) => AppEvent(
    id: event.id,
    groupId: event.groupId,
    groupName: event.groupName,
    actorId: event.actorId,
    actorName: event.actorName,
    actorColor: event.actorColor,
    kind: event.kind,
    createdAt: event.createdAt,
    subject: event.subject,
    amount: event.amount,
    currency: event.currency,
  );

  @override
  Future<List<AppEvent>> history(String groupId) async {
    _role(groupId);
    return [..._history[groupId]!];
  }

  // --- Sample data -------------------------------------------------------

  /// Goes through the public methods, so the sample data obeys the rules too.
  Future<void> _seed() async {
    _people.addAll({
      'deniz': (name: 'Deniz Aksoy', color: 0),
      'mert': (name: 'Mert Yalçın', color: 1),
      'elif': (name: 'Elif Demir', color: 2),
      'can': (name: 'Can Öztürk', color: 3),
      'zeynep': (name: 'Zeynep Kaya', color: 4),
    });
    // All-zero IBANs: visibly fake and rejected by any bank.
    final iban = 'TR${'0' * 24}';
    _methods['deniz'] = [PaymentMethod(id: _id('iban'), label: 'Maaş hesabı', iban: iban)];
    _methods['mert'] = [PaymentMethod(id: _id('iban'), label: 'Vadesiz hesap', iban: iban)];

    final start = _now();
    final today = DateTime(start.year, start.month, start.day);
    DateTime day(int ago) => DateTime(today.year, today.month, today.day - ago);

    Future<String> spend(
      String groupId,
      String who,
      int ago,
      String title,
      String category,
      int amount,
      List<String> among, {
      String currency = 'TRY',
      SplitMode mode = SplitMode.equal,
      List<int>? weights,
      String note = '',
    }) {
      _userId = who;
      _now = () => day(ago).add(const Duration(hours: 20));
      final entered = weights ?? List.filled(among.length, 1);
      final shares = split(mode, amount, entered).shares;
      return saveExpense(
        ExpenseDraft(
          groupId: groupId,
          title: title,
          categoryId: category,
          amount: amount,
          currency: currency,
          mode: mode,
          note: note,
          spentOn: day(ago),
          paidBy: who,
          shares: [
            for (final (index, userId) in among.indexed)
              (userId: userId, weight: entered[index], share: shares[index]),
          ],
        ),
      );
    }

    const home = 'group-home';
    _addGroup(const Group(id: home, name: 'Bizim ev', icon: 'home', currency: 'TRY'), {
      'elif': GroupRole.owner,
      'deniz': GroupRole.admin,
      'can': GroupRole.member,
    });
    const flat = ['elif', 'deniz', 'can'];
    await spend(home, 'elif', 24, 'Kira', 'home', 3600000, flat);
    await spend(home, 'deniz', 20, 'Haftalık market', 'groceries', 284050, flat);
    await spend(home, 'can', 15, 'İnternet', 'bills', 64990, flat);
    await spend(home, 'deniz', 11, 'Elektrik', 'bills', 147320, flat);
    await spend(home, 'elif', 6, 'Market', 'groceries', 193575, flat);
    _userId = 'deniz';
    await setBudget(home, 'groceries', 600000);
    await setBudget(home, 'bills', 200000);

    const office = 'group-office';
    _addGroup(const Group(id: office, name: 'Hackathon ekibi', icon: 'work', currency: 'TRY'), {
      'mert': GroupRole.owner,
      'deniz': GroupRole.member,
    });
    await spend(office, 'mert', 9, 'Pizza', 'food', 92000, ['mert', 'deniz']);
    _userId = 'mert';
    await recordSettlement(office, from: 'deniz', to: 'mert', amount: 46000);

    const trip = 'group-trip';
    _addGroup(const Group(id: trip, name: 'Kaş tatili', icon: 'beach', currency: 'TRY'), {
      'deniz': GroupRole.owner,
      'mert': GroupRole.admin,
      'elif': GroupRole.member,
      'can': GroupRole.member,
      'zeynep': GroupRole.viewer,
    });
    const crew = ['deniz', 'mert', 'elif', 'can'];
    _userId = 'deniz';
    final ali = await addGuest(trip, 'Ali');
    await spend(trip, 'mert', 5, 'Bungalov, 2 gece', 'lodging', 1240000, crew);
    await spend(trip, 'can', 5, 'Benzin', 'transport', 185000, crew);
    await spend(trip, 'elif', 4, 'Kahvaltılık', 'groceries', 112450, [...crew, ali]);
    final tour = await spend(
      trip,
      'deniz',
      3,
      'Tekne turu',
      'fun',
      24000,
      crew,
      currency: 'EUR',
      note: 'Öğle yemeği dahil. Kaptan nakit aldı.',
    );
    await spend(
      trip,
      'deniz',
      2,
      'Balıkçıda akşam yemeği',
      'food',
      426000,
      crew,
      mode: SplitMode.shares,
      weights: [1, 1, 1, 2],
    );
    _userId = 'elif';
    await addComment(tour, 'Fotoğrafları gruba attım.');
    _userId = 'mert';
    await addComment(tour, 'Bir daha gitsek yine bu tekne.');
    _userId = 'can';
    _now = () => day(1).add(const Duration(hours: 12));
    await recordSettlement(trip, from: 'can', to: 'deniz', amount: 150000);

    _userId = null;
  }
}
