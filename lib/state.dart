import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/repository.dart';
import 'domain/models.dart';

/// Overridden in `main` and in tests.
final repositoryProvider = Provider<Repository>((ref) => throw UnimplementedError());

final nowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final userIdProvider = StreamProvider<String?>((ref) async* {
  final repository = ref.watch(repositoryProvider);
  yield repository.currentUserId;
  yield* repository.authChanges;
});

/// Counts data changes. Every read below watches it, so a write anywhere
/// refreshes all of them and screens never invalidate by hand.
final _revisionProvider = StreamProvider<int>((ref) async* {
  ref.watch(userIdProvider);
  var revision = 0;
  yield revision;
  await for (final _ in ref.watch(repositoryProvider).changes) {
    yield ++revision;
  }
});

Repository _fresh(Ref ref) {
  ref.watch(_revisionProvider);
  return ref.watch(repositoryProvider);
}

// `autoDispose` on every read: a provider that is kept alive hands the last
// person's data to whoever signs in next, until (or unless) theirs loads.
final ledgersProvider = FutureProvider.autoDispose<List<Ledger>>((ref) => _fresh(ref).ledgers());

/// Null once the group is gone or the user has left it.
final ledgerProvider = Provider.autoDispose.family<AsyncValue<Ledger?>, String>((ref, groupId) {
  Ledger? find(List<Ledger> ledgers) => ledgers.where((ledger) => ledger.group.id == groupId).firstOrNull;
  final value = ref.watch(ledgersProvider);
  // `whenData` forgets the old value while reloading, which would reset a half-filled form.
  if (value.valueOrNull case final ledgers?) return AsyncData(find(ledgers));
  return value.whenData(find);
});

final profileProvider = FutureProvider.autoDispose<Profile>((ref) => _fresh(ref).profile());

final notificationsProvider = FutureProvider.autoDispose<List<AppEvent>>(
  (ref) => _fresh(ref).notifications(),
);

final historyProvider = FutureProvider.autoDispose.family<List<AppEvent>, String>(
  (ref, groupId) => _fresh(ref).history(groupId),
);

final commentsProvider = FutureProvider.autoDispose.family<List<Comment>, String>(
  (ref, expenseId) => _fresh(ref).comments(expenseId),
);

final paymentMethodsProvider = FutureProvider.autoDispose.family<List<PaymentMethod>, String>(
  (ref, userId) => _fresh(ref).paymentMethods(userId),
);
