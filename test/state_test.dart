import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:splitpay/app.dart';
import 'package:splitpay/data/repository.dart';
import 'package:splitpay/domain/models.dart';
import 'package:splitpay/state.dart';

import 'fake_repository.dart';
import 'support.dart';

/// Holds back every list of groups until [next] completes.
class _SlowRepository implements Repository {
  _SlowRepository(this._inner);

  final FakeRepository _inner;
  Completer<List<Ledger>> next = Completer();

  @override
  String? get currentUserId => _inner.currentUserId;
  @override
  Stream<String?> get authChanges => _inner.authChanges;
  @override
  Stream<void> get changes => _inner.changes;
  @override
  Future<List<Ledger>> ledgers() => next.future;
  @override
  Future<List<AppEvent>> notifications() => _inner.notifications();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('the next person to sign in never sees the last one\'s groups', (tester) async {
    await initializeDateFormatting('tr_TR');
    final people = await FakeRepository.create(now: () => testNow);
    people.actAs('deniz');
    final repository = _SlowRepository(people);
    repository.next.complete(await people.ledgers());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          repositoryProvider.overrideWithValue(repository),
          nowProvider.overrideWithValue(() => testNow),
        ],
        child: const SplitPayApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kaş tatili'), findsOneWidget);

    people.actAs(null);
    await tester.pumpAndSettle();
    repository.next = Completer();
    people.actAs('mert');
    // Not `pumpAndSettle`: the loading indicator never settles.
    for (var frame = 0; frame < 3; frame++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Kaş tatili'), findsNothing);

    repository.next.completeError(const AppException('offline'));
    await tester.pumpAndSettle();
    expect(find.text('Yüklenemedi'), findsOneWidget);
    expect(find.text('Kaş tatili'), findsNothing);
  });
}
