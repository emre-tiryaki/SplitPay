import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/models.dart';
import 'repository.dart';

class SupabaseRepository implements Repository {
  SupabaseRepository(this._client) {
    _client.auth.onAuthStateChange.listen((state) {
      final userId = state.session?.user.id;
      if (userId == _listeningAs) return;
      _listeningAs = userId;
      _switchListener(userId);
      _authChanges.add(userId);
    }, onError: (Object _) {});
  }

  final SupabaseClient _client;
  final _authChanges = StreamController<String?>.broadcast();
  final _changes = StreamController<void>.broadcast();
  String? _listeningAs;
  RealtimeChannel? _channel;
  Timer? _debounce;

  static const _ledgerColumns =
      '*, group_members(*, profiles(full_name, color, guest_of)), '
      'expenses(*, expense_splits(*), expense_receipts(path)), settlements(*), group_budgets(*)';

  Future<void> _switchListener(String? userId) async {
    final old = _channel;
    _channel = null;
    if (old != null) await _client.removeChannel(old);
    if (userId != null && userId == _listeningAs) _channel = _listen();
  }

  RealtimeChannel _listen() {
    final channel = _client.channel('ledger');
    for (final table in const ['expenses', 'settlements', 'group_members', 'notifications']) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        // One saved expense touches several rows; refetch once.
        callback: (_) {
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 400), () => _changes.add(null));
        },
      );
    }
    return channel.subscribe();
  }

  @override
  String? get currentUserId => _client.auth.currentUser?.id;

  @override
  Stream<String?> get authChanges => _authChanges.stream;

  @override
  Stream<void> get changes => _changes.stream;

  /// Translates backend failures into [AppException]s.
  Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PostgrestException catch (error) {
      throw AppException(
        AppException.knownCodes.firstWhere(
          (code) => error.message.contains(code),
          orElse: () => error.code == '42501' ? 'not_allowed' : 'unknown',
        ),
      );
    } on AuthRetryableFetchException {
      throw const AppException('offline');
    } on AuthException catch (error) {
      if (error.statusCode == '429') throw const AppException('rate_limited');
      throw AppException(error.code ?? 'unknown');
    } on StorageException catch (error) {
      throw AppException(error.statusCode == '403' ? 'not_allowed' : 'unknown');
    } on SocketException {
      throw const AppException('offline');
    } on TimeoutException {
      throw const AppException('offline');
    } on Exception catch (error) {
      // package:http wraps socket errors in ClientException, which is not exported here.
      if (error.toString().contains('SocketException')) throw const AppException('offline');
      rethrow;
    }
  }

  Future<T> _mutate<T>(Future<T> Function() action) async {
    final result = await _run(action);
    _changes.add(null);
    return result;
  }

  static String _date(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  @override
  Future<void> signIn(String email, String password) =>
      _run(() => _client.auth.signInWithPassword(email: email, password: password));

  @override
  Future<bool> signUp(String name, String email, String password) => _run(() async {
    final response = await _client.auth.signUp(email: email, password: password, data: {'full_name': name});
    return response.session != null;
  });

  @override
  Future<void> requestPasswordCode(String email) => _run(() => _client.auth.resetPasswordForEmail(email));

  @override
  Future<void> resetPassword(String email, String code, String newPassword) => _run(() async {
    await _client.auth.verifyOTP(email: email, token: code, type: OtpType.recovery);
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  });

  @override
  Future<void> signOut() => _run(() => _client.auth.signOut());

  @override
  Future<Profile> profile() => _run(() async {
    final user = _client.auth.currentUser!;
    final row = await _client.from('profiles').select().eq('id', user.id).single();
    return Profile(id: user.id, name: row['full_name'], color: row['color'], email: user.email ?? '');
  });

  @override
  Future<void> updateProfile(String name, int color) => _mutate(
    () => _client.from('profiles').update({'full_name': name, 'color': color}).eq('id', currentUserId!),
  );

  @override
  Future<List<PaymentMethod>> paymentMethods(String userId) => _run(() async {
    final rows = await _client.from('payment_methods').select().eq('user_id', userId).order('created_at');
    return rows.map(PaymentMethod.fromJson).toList();
  });

  @override
  Future<void> addPaymentMethod(String label, String iban) =>
      _mutate(() => _client.from('payment_methods').insert({'label': label, 'iban': iban}));

  @override
  Future<void> deletePaymentMethod(String id) =>
      _mutate(() => _client.from('payment_methods').delete().eq('id', id));

  // shortcut: loads whole groups in one request, split history by month once groups reach thousands of expenses.
  @override
  Future<List<Ledger>> ledgers() => _run(() async {
    final rows = await _client.from('groups').select(_ledgerColumns).order('created_at', ascending: false);
    return rows.map(Ledger.fromJson).toList();
  });

  @override
  Future<String> createGroup(String name, String icon, String currency, {List<String> guests = const []}) =>
      _mutate(
        () => _client.rpc<String>(
          'create_group',
          params: {'p_name': name, 'p_icon': icon, 'p_currency': currency, 'p_guests': guests},
        ),
      );

  /// RLS filters forbidden rows instead of failing, so an empty result means "refused".
  Future<void> _requireRow(Future<List<Json>> request) async {
    if ((await request).isEmpty) throw const AppException('not_allowed');
  }

  @override
  Future<void> updateGroup(String groupId, String name, String icon) => _mutate(
    () => _requireRow(
      _client.from('groups').update({'name': name, 'icon': icon}).eq('id', groupId).select('id'),
    ),
  );

  @override
  Future<void> deleteGroup(String groupId) =>
      _mutate(() => _requireRow(_client.from('groups').delete().eq('id', groupId).select('id')));

  @override
  Future<void> setBudget(String groupId, String categoryId, int? amount) => _mutate(() async {
    if (amount == null) {
      await _client.from('group_budgets').delete().eq('group_id', groupId).eq('category_id', categoryId);
    } else {
      await _client.from('group_budgets').upsert({
        'group_id': groupId,
        'category_id': categoryId,
        'amount_minor': amount,
      });
    }
  });

  @override
  Future<String> createInvite(String groupId, GroupRole role) =>
      _run(() => _client.rpc<String>('create_invite', params: {'p_group': groupId, 'p_role': role.name}));

  @override
  Future<String> acceptInvite(String code) =>
      _mutate(() => _client.rpc<String>('accept_invite', params: {'p_code': code}));

  @override
  Future<String> addGuest(String groupId, String name) =>
      _mutate(() => _client.rpc<String>('add_guest', params: {'p_group': groupId, 'p_name': name}));

  @override
  Future<void> renameGuest(String groupId, String userId, String name) => _mutate(
    () => _client.rpc<void>('rename_guest', params: {'p_group': groupId, 'p_user': userId, 'p_name': name}),
  );

  @override
  Future<void> setRole(String groupId, String userId, GroupRole role) => _mutate(
    () => _client.rpc<void>(
      'set_member_role',
      params: {'p_group': groupId, 'p_user': userId, 'p_role': role.name},
    ),
  );

  @override
  Future<void> removeMember(String groupId, String userId) =>
      _mutate(() => _client.rpc<void>('remove_member', params: {'p_group': groupId, 'p_user': userId}));

  @override
  Future<double> rate(String base, String quote, DateTime date) => _run(() async {
    try {
      final response = await _client.functions.invoke(
        'get-rate',
        body: {'base': base, 'quote': quote, 'date': _date(date)},
      );
      return ((response.data as Json)['rate'] as num).toDouble();
    } on FunctionException {
      throw const AppException('rate_missing');
    }
  });

  @override
  Future<String> saveExpense(ExpenseDraft draft, {String? id}) => _mutate(
    () => _client.rpc<String>(
      'save_expense',
      params: {
        'p_id': id,
        'p_group': draft.groupId,
        'p_title': draft.title,
        'p_category': draft.categoryId,
        'p_amount': draft.amount,
        'p_currency': draft.currency,
        'p_paid_by': draft.paidBy,
        'p_spent_on': _date(draft.spentOn),
        'p_mode': draft.mode.name,
        'p_note': draft.note,
        'p_splits': [
          for (final share in draft.shares)
            {'user_id': share.userId, 'weight': share.weight, 'share_minor': share.share},
        ],
      },
    ),
  );

  @override
  Future<void> deleteExpense(String expenseId) =>
      _mutate(() => _client.rpc<void>('delete_expense', params: {'p_id': expenseId}));

  @override
  Future<void> addReceipt(String groupId, String expenseId, Uint8List bytes, String mimeType) =>
      _mutate(() async {
        final extension = mimeType.split('/').last;
        final path = '$groupId/$expenseId/${DateTime.now().microsecondsSinceEpoch}.$extension';
        await _client.storage
            .from('receipts')
            .uploadBinary(path, bytes, fileOptions: FileOptions(contentType: mimeType));
        await _client.from('expense_receipts').insert({'expense_id': expenseId, 'path': path});
      });

  @override
  Future<Uint8List> receipt(String path) => _run(() => _client.storage.from('receipts').download(path));

  @override
  Future<List<Comment>> comments(String expenseId) => _run(() async {
    final rows = await _client
        .from('expense_comments')
        .select()
        .eq('expense_id', expenseId)
        .order('created_at');
    return rows.map(Comment.fromJson).toList();
  });

  @override
  Future<void> addComment(String expenseId, String body) =>
      _mutate(() => _client.from('expense_comments').insert({'expense_id': expenseId, 'body': body}));

  @override
  Future<void> recordSettlement(
    String groupId, {
    required String from,
    required String to,
    required int amount,
  }) => _mutate(
    () => _client.rpc<String>(
      'record_settlement',
      params: {'p_group': groupId, 'p_from': from, 'p_to': to, 'p_amount': amount},
    ),
  );

  @override
  Future<void> decideSettlement(String settlementId, {required bool accept}) => _mutate(
    () => _client.rpc<void>('decide_settlement', params: {'p_id': settlementId, 'p_accept': accept}),
  );

  @override
  Future<List<AppEvent>> notifications() => _run(() async {
    final rows = await _client
        .from('notifications')
        .select('*, groups(name), actor:profiles!notifications_actor_id_fkey(full_name, color)')
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map(AppEvent.fromJson).toList();
  });

  @override
  Future<void> markNotificationsRead() => _mutate(
    () => _client
        .from('notifications')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .isFilter('read_at', null),
  );

  @override
  Future<List<AppEvent>> history(String groupId) => _run(() async {
    final rows = await _client
        .from('activity_log')
        .select('*, groups(name), actor:profiles(full_name, color)')
        .eq('group_id', groupId)
        .order('created_at', ascending: false)
        .limit(200);
    return rows.map(AppEvent.fromJson).toList();
  });
}
