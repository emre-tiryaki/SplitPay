import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/balances.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../state.dart';
import '../ui/event_tile.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(notificationsProvider).valueOrNull?.where((event) => event.unread).length ?? 0;
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (index) => shell.goBranch(index, initialLocation: index == shell.currentIndex),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.groups_2_outlined),
            selectedIcon: Icon(Icons.groups_2),
            label: 'Gruplar',
          ),
          NavigationDestination(
            icon: Badge.count(
              count: unread,
              isLabelVisible: unread > 0,
              child: const Icon(Icons.notifications_none_outlined),
            ),
            selectedIcon: const Icon(Icons.notifications),
            label: 'Bildirimler',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class GroupsScreen extends ConsumerWidget {
  const GroupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(userIdProvider).valueOrNull;
    return Scaffold(
      body: SafeArea(
        child: AsyncView(
          value: ref.watch(ledgersProvider),
          onRetry: () => ref.invalidate(ledgersProvider),
          builder: (ledgers) => ledgers.isEmpty || userId == null
              ? const _NoGroups()
              : RefreshIndicator(
                  onRefresh: () => ref.refresh(ledgersProvider.future),
                  child: _GroupList(ledgers: ledgers, userId: userId),
                ),
        ),
      ),
    );
  }
}

class _NoGroups extends StatelessWidget {
  const _NoGroups();

  @override
  Widget build(BuildContext context) => Guidance(
    title: 'Henüz grubun yok',
    body: 'Bir grup kurup arkadaşlarını çağır veya sana gelen davet koduyla katıl.',
    action: Column(
      children: [
        FilledButton(onPressed: () => context.push('/new-group'), child: const Text('Grup kur')),
        TextButton(onPressed: () => context.push('/join'), child: const Text('Kodla katıl')),
      ],
    ),
  );
}

class _GroupList extends StatelessWidget {
  const _GroupList({required this.ledgers, required this.userId});

  final List<Ledger> ledgers;
  final String userId;

  @override
  Widget build(BuildContext context) {
    final balances = {for (final ledger in ledgers) ledger.group.id: netBalances(ledger)[userId] ?? 0};
    // Groups may use different currencies, which are never added together.
    final totals = <String, int>{};
    for (final ledger in ledgers) {
      totals.update(
        ledger.group.currency,
        (total) => total + balances[ledger.group.id]!,
        ifAbsent: () => balances[ledger.group.id]!,
      );
    }
    final toApprove = [
      for (final ledger in ledgers)
        for (final settlement in ledger.settlements)
          if (settlement.status == SettlementStatus.pending && settlement.to == userId) (ledger, settlement),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        for (final MapEntry(key: currency, value: total) in totals.entries)
          _Total(total: total, currency: currency),
        if (toApprove.isNotEmpty) ...[
          const SizedBox(height: 20),
          for (final (ledger, settlement) in toApprove)
            _ApprovalNotice(ledger: ledger, settlement: settlement),
        ],
        SectionTitle(
          'Gruplar',
          action: TextButton(onPressed: () => context.push('/join'), child: const Text('Kodla katıl')),
        ),
        for (final ledger in ledgers) ...[
          _GroupTile(ledger: ledger, balance: balances[ledger.group.id]!),
          const Divider(),
        ],
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: () => context.push('/new-group'),
          icon: const Icon(Icons.add),
          label: const Text('Grup kur'),
        ),
      ],
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.total, required this.currency});

  final int total;
  final String currency;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(switch (total) {
            0 => 'Bütün hesapların kapalı',
            > 0 => 'Toplam alacağın',
            _ => 'Toplam borcun',
          }, style: context.text.bodyLarge?.copyWith(color: context.scheme.onSurfaceVariant)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatMoney(total.abs(), currency),
              style: context.text.displaySmall?.copyWith(
                color: context.split.forBalance(total, context.scheme.onSurface),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ApprovalNotice extends StatelessWidget {
  const _ApprovalNotice({required this.ledger, required this.settlement});

  final Ledger ledger;
  final Settlement settlement;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: saffron,
      borderRadius: BorderRadius.circular(10),
      child: ListTile(
        textColor: context.scheme.onSecondary,
        iconColor: context.scheme.onSecondary,
        title: Text('${ledger.member(settlement.from).name} onayını bekliyor'),
        subtitle: Text('${formatMoney(settlement.amount, ledger.group.currency)}, ${ledger.group.name}'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/groups/${ledger.group.id}'),
      ),
    ),
  );
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.ledger, required this.balance});

  final Ledger ledger;
  final int balance;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: 6),
    leading: Icon(
      groupIcons[ledger.group.icon] ?? Icons.groups_2_outlined,
      size: 28,
      color: context.scheme.primary,
    ),
    title: Text(ledger.group.name, style: context.text.titleMedium),
    subtitle: Text('${ledger.activeMembers.length} kişi'),
    trailing: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (balance != 0)
          Text(
            formatMoney(balance.abs(), ledger.group.currency),
            style: context.text.titleSmall?.copyWith(
              color: context.split.forBalance(balance, context.scheme.onSurface),
            ),
          ),
        Text(switch (balance) {
          0 => 'hesap kapalı',
          > 0 => 'alacağın',
          _ => 'borcun',
        }, style: context.text.labelSmall?.copyWith(color: context.scheme.onSurfaceVariant)),
      ],
    ),
    onTap: () => context.push('/groups/${ledger.group.id}'),
  );
}

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(notificationsProvider);
    final hasUnread = value.valueOrNull?.any((event) => event.unread) ?? false;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bildirimler'),
        actions: [
          if (hasUnread)
            IconButton(
              tooltip: 'Tümünü okundu say',
              icon: const Icon(Icons.done_all),
              onPressed: () async {
                try {
                  await ref.read(repositoryProvider).markNotificationsRead();
                } on Exception catch (error) {
                  if (context.mounted) showMessage(context, errorText(error));
                }
              },
            ),
        ],
      ),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(notificationsProvider),
        builder: (events) => events.isEmpty
            ? const Guidance(
                title: 'Bildirimin yok',
                body: 'Seni ilgilendiren harcama, ödeme ve yorumlar burada görünür.',
              )
            : ListView.separated(
                padding: pagePadding,
                itemCount: events.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, index) => EventTile(
                  event: events[index],
                  showGroup: true,
                  onTap: () => context.push('/groups/${events[index].groupId}'),
                ),
              ),
      ),
    );
  }
}
