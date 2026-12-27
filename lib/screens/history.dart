import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models.dart';
import '../state.dart';
import '../ui/event_tile.dart';
import '../ui/widgets.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key, required this.ledger});

  final Ledger ledger;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Grup geçmişi')),
    body: AsyncView(
      value: ref.watch(historyProvider(ledger.group.id)),
      onRetry: () => ref.invalidate(historyProvider(ledger.group.id)),
      builder: (events) => events.isEmpty
          ? const Guidance(title: 'Geçmiş boş', body: 'Gruptaki her değişiklik burada kayıtlı kalır.')
          : ListView.separated(
              padding: pagePadding,
              itemCount: events.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (_, index) => EventTile(event: events[index]),
            ),
    ),
  );
}
