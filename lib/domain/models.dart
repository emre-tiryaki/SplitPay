/// Names with the same key count as the same name: case and the Turkish dot of i do not matter.
String nameKey(String name) => name.trim().replaceAll(RegExp('[İIı]'), 'i').toLowerCase();

enum GroupRole {
  owner,
  admin,
  member,
  viewer;

  bool get canWrite => this != viewer;
  bool get isManager => this == owner || this == admin;

  /// Whether someone with this role may give [target] the role [next].
  bool canChangeRole(GroupRole target, GroupRole next) =>
      this == owner || (this == admin && !target.isManager && !next.isManager);

  bool canRemove(GroupRole target) =>
      target != owner && (this == owner || (this == admin && target != admin));
}

enum SplitMode { equal, exact, percent, shares }

enum SettlementStatus { pending, confirmed, rejected }

enum EventKind {
  groupCreated('group_created'),
  memberJoined('member_joined'),
  memberLeft('member_left'),
  roleChanged('role_changed'),
  expenseAdded('expense_added'),
  expenseUpdated('expense_updated'),
  expenseDeleted('expense_deleted'),
  commentAdded('comment_added'),
  settlementRequested('settlement_requested'),
  settlementConfirmed('settlement_confirmed'),
  settlementRejected('settlement_rejected');

  const EventKind(this.id);
  final String id;

  static EventKind parse(String id) => values.firstWhere((kind) => kind.id == id);
}

const categories = {
  'food': 'Yemek',
  'groceries': 'Market',
  'home': 'Ev ve kira',
  'bills': 'Faturalar',
  'transport': 'Ulaşım',
  'lodging': 'Konaklama',
  'fun': 'Eğlence',
  'other': 'Diğer',
};

typedef Json = Map<String, dynamic>;

class Profile {
  const Profile({required this.id, required this.name, required this.color, required this.email});

  final String id;
  final String name;
  final int color;
  final String email;
}

class Group {
  const Group({required this.id, required this.name, required this.icon, required this.currency});

  Group.fromJson(Json json)
    : this(id: json['id'], name: json['name'], icon: json['icon'], currency: json['currency']);

  final String id;
  final String name;
  final String icon;
  final String currency;
}

class Member {
  const Member({
    required this.userId,
    required this.name,
    required this.color,
    required this.role,
    this.active = true,
    this.isGuest = false,
  });

  Member.fromJson(Json json)
    : this(
        userId: json['user_id'],
        name: json['profiles']['full_name'],
        color: json['profiles']['color'],
        role: GroupRole.values.byName(json['role']),
        active: json['left_at'] == null,
        isGuest: json['profiles']['guest_of'] != null,
      );

  final String userId;
  final String name;
  final int color;
  final GroupRole role;

  /// False once the person has left; kept so old expenses still show a name.
  final bool active;

  /// Has only a name, no account. Cannot sign in, approve payments or hold a role.
  final bool isGuest;
}

class Share {
  const Share({required this.userId, required this.weight, required this.share, required this.baseShare});

  Share.fromJson(Json json)
    : this(
        userId: json['user_id'],
        weight: json['weight'],
        share: json['share_minor'],
        baseShare: json['base_share_minor'],
      );

  final String userId;

  /// The value the user entered; its meaning depends on the split mode.
  final int weight;

  /// In the expense currency.
  final int share;

  /// In the group currency.
  final int baseShare;
}

class Expense {
  const Expense({
    required this.id,
    required this.title,
    required this.categoryId,
    required this.amount,
    required this.currency,
    required this.rate,
    required this.baseAmount,
    required this.mode,
    required this.note,
    required this.spentOn,
    required this.paidBy,
    required this.createdBy,
    required this.createdAt,
    required this.shares,
    this.receipts = const [],
  });

  Expense.fromJson(Json json)
    : this(
        id: json['id'],
        title: json['title'],
        categoryId: json['category_id'],
        amount: json['amount_minor'],
        currency: json['currency'],
        rate: (json['rate'] as num).toDouble(),
        baseAmount: json['base_amount_minor'],
        mode: SplitMode.values.byName(json['split_mode']),
        note: json['note'],
        spentOn: DateTime.parse(json['spent_on']),
        paidBy: json['paid_by'],
        createdBy: json['created_by'],
        createdAt: DateTime.parse(json['created_at']).toLocal(),
        shares: [for (final row in json['expense_splits'] as List) Share.fromJson(row as Json)],
        receipts: [for (final row in json['expense_receipts'] as List) (row as Json)['path'] as String],
      );

  final String id;
  final String title;
  final String categoryId;
  final int amount;
  final String currency;

  /// Group currency units per expense currency unit, frozen when saved.
  final double rate;
  final int baseAmount;
  final SplitMode mode;
  final String note;
  final DateTime spentOn;
  final String paidBy;
  final String createdBy;
  final DateTime createdAt;
  final List<Share> shares;
  final List<String> receipts;

  int baseShareOf(String userId) =>
      shares.where((share) => share.userId == userId).fold(0, (sum, share) => sum + share.baseShare);
}

/// What the user submits; the backend derives rate and converted amounts.
class ExpenseDraft {
  const ExpenseDraft({
    required this.groupId,
    required this.title,
    required this.categoryId,
    required this.amount,
    required this.currency,
    required this.mode,
    required this.note,
    required this.spentOn,
    required this.paidBy,
    required this.shares,
  });

  final String groupId;
  final String title;
  final String categoryId;
  final int amount;
  final String currency;
  final SplitMode mode;
  final String note;
  final DateTime spentOn;
  final String paidBy;
  final List<({String userId, int weight, int share})> shares;
}

class Settlement {
  const Settlement({
    required this.id,
    required this.from,
    required this.to,
    required this.amount,
    required this.status,
    required this.createdAt,
  });

  Settlement.fromJson(Json json)
    : this(
        id: json['id'],
        from: json['from_user'],
        to: json['to_user'],
        amount: json['amount_minor'],
        status: SettlementStatus.values.byName(json['status']),
        createdAt: DateTime.parse(json['created_at']).toLocal(),
      );

  final String id;
  final String from;
  final String to;
  final int amount;
  final SettlementStatus status;
  final DateTime createdAt;
}

/// Everything known about one group. Expenses and settlements are newest first.
class Ledger {
  const Ledger({
    required this.group,
    required this.members,
    required this.expenses,
    required this.settlements,
    required this.budgets,
  });

  factory Ledger.fromJson(Json json) {
    List<T> rows<T>(String key, T Function(Json) parse) => [
      for (final row in json[key] as List) parse(row as Json),
    ];
    return Ledger(
      group: Group.fromJson(json),
      members: rows('group_members', Member.fromJson)..sort(_byRole),
      expenses: rows('expenses', Expense.fromJson)..sort(newestFirst),
      settlements: rows('settlements', Settlement.fromJson)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      budgets: {
        for (final row in json['group_budgets'] as List)
          (row as Json)['category_id'] as String: row['amount_minor'] as int,
      },
    );
  }

  final Group group;
  final List<Member> members;
  final List<Expense> expenses;
  final List<Settlement> settlements;

  /// Monthly budget per category id, in the group currency.
  final Map<String, int> budgets;

  Iterable<Member> get activeMembers => members.where((member) => member.active);

  Member member(String userId) => members.firstWhere(
    (member) => member.userId == userId,
    orElse: () => Member(userId: userId, name: 'Eski üye', color: 0, role: GroupRole.viewer, active: false),
  );

  bool canEdit(Expense expense, String userId) {
    final role = member(userId).role;
    return role.isManager || (role.canWrite && expense.createdBy == userId);
  }

  static int newestFirst(Expense a, Expense b) {
    final byDate = b.spentOn.compareTo(a.spentOn);
    return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
  }

  static int _byRole(Member a, Member b) {
    final byRole = a.role.index.compareTo(b.role.index);
    return byRole != 0 ? byRole : a.name.compareTo(b.name);
  }
}

class Comment {
  const Comment({required this.id, required this.userId, required this.body, required this.createdAt});

  Comment.fromJson(Json json)
    : this(
        id: json['id'],
        userId: json['user_id'],
        body: json['body'],
        createdAt: DateTime.parse(json['created_at']).toLocal(),
      );

  final String id;
  final String userId;
  final String body;
  final DateTime createdAt;
}

/// A notification or a line in the group history.
class AppEvent {
  const AppEvent({
    required this.id,
    required this.groupId,
    required this.groupName,
    required this.actorId,
    required this.actorName,
    required this.actorColor,
    required this.kind,
    required this.createdAt,
    this.subject = '',
    this.amount,
    this.currency,
    this.unread = false,
  });

  AppEvent.fromJson(Json json)
    : this(
        id: json['id'],
        groupId: json['group_id'],
        groupName: json['groups']['name'],
        actorId: json['actor_id'],
        actorName: json['actor']?['full_name'] ?? 'Eski üye',
        actorColor: json['actor']?['color'] ?? 0,
        kind: EventKind.parse(json['kind']),
        createdAt: DateTime.parse(json['created_at']).toLocal(),
        subject: json['subject'],
        amount: json['amount_minor'],
        currency: json['currency'],
        unread: json.containsKey('read_at') && json['read_at'] == null,
      );

  final String id;
  final String groupId;
  final String groupName;
  final String actorId;
  final String actorName;
  final int actorColor;
  final EventKind kind;
  final DateTime createdAt;
  final String subject;
  final int? amount;
  final String? currency;
  final bool unread;
}

class PaymentMethod {
  const PaymentMethod({required this.id, required this.label, required this.iban});

  PaymentMethod.fromJson(Json json) : this(id: json['id'], label: json['label'], iban: json['iban']);

  final String id;
  final String label;
  final String iban;
}
