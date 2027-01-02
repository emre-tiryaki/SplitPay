import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/balances.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../state.dart';
import '../ui/slip.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class GroupScreen extends ConsumerWidget {
  const GroupScreen({super.key, required this.ledger});

  final Ledger ledger;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final group = ledger.group;
    final userId = ref.watch(userIdProvider).valueOrNull ?? '';
    final canWrite = ledger.member(userId).role.canWrite;
    final toApprove = ledger.settlements.where(
      (settlement) => settlement.status == SettlementStatus.pending && settlement.to == userId,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(group.name),
        actions: [
          IconButton(
            tooltip: 'Üyeler',
            icon: const Icon(Icons.people_outline),
            onPressed: () => context.push('/groups/${group.id}/members'),
          ),
          IconButton(
            tooltip: 'İstatistik',
            icon: const Icon(Icons.bar_chart_outlined),
            onPressed: () => context.push('/groups/${group.id}/stats'),
          ),
          IconButton(
            tooltip: 'Grup ayarları',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/groups/${group.id}/settings'),
          ),
        ],
      ),
      floatingActionButton: canWrite
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/groups/${group.id}/new-expense'),
              icon: const Icon(Icons.add),
              label: const Text('Harcama ekle'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(ledgersProvider.future),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              sliver: SliverList.list(
                children: [
                  for (final settlement in toApprove)
                    SettlementApproval(ledger: ledger, settlement: settlement),
                  _MyAccount(ledger: ledger, userId: userId),
                  if (ledger.expenses.isNotEmpty)
                    SectionTitle(
                      'Harcamalar',
                      action: IconButton(
                        tooltip: 'Harcama ara',
                        icon: const Icon(Icons.search),
                        onPressed: () => context.push('/groups/${group.id}/search'),
                      ),
                    ),
                ],
              ),
            ),
            if (ledger.expenses.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Guidance(
                  title: 'Henüz harcama yok',
                  body: canWrite
                      ? 'İlk harcamayı ekle, payları birlikte görün.'
                      : 'Üyeler harcama ekledikçe burada görürsün.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 104),
                sliver: SliverList.separated(
                  itemCount: ledger.expenses.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (context, index) =>
                      ExpenseTile(ledger: ledger, expense: ledger.expenses[index], userId: userId),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MyAccount extends StatelessWidget {
  const _MyAccount({required this.ledger, required this.userId});

  final Ledger ledger;
  final String userId;

  @override
  Widget build(BuildContext context) {
    final currency = ledger.group.currency;
    var total = 0;
    var paid = 0;
    var share = 0;
    for (final expense in ledger.expenses) {
      total += expense.baseAmount;
      if (expense.paidBy == userId) paid += expense.baseAmount;
      share += expense.baseShareOf(userId);
    }
    final balance = netBalances(ledger)[userId] ?? 0;
    final settled = balance - (paid - share);

    return Slip(
      title: 'Senin hesabın',
      children: [
        SlipRow('Grubun harcaması', formatMoney(total, currency)),
        SlipRow('Senin payın', formatMoney(share, currency)),
        SlipRow('Cebinden çıkan', formatMoney(paid, currency)),
        if (settled != 0)
          SlipRow(settled > 0 ? 'Ödediğin borç' : 'Aldığın ödeme', formatMoney(settled.abs(), currency)),
        const SlipRule(),
        SlipRow(
          switch (balance) {
            0 => 'Hesabın kapalı',
            > 0 => 'Alacağın',
            _ => 'Borcun',
          },
          formatMoney(balance.abs(), currency),
          strong: true,
          valueColor: context.split.forBalance(balance, context.scheme.onSurface),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => context.push('/groups/${ledger.group.id}/settle'),
          child: const Text('Kim kime ödeyecek?'),
        ),
      ],
    );
  }
}

/// Asks the receiver whether a reported payment arrived.
class SettlementApproval extends ConsumerWidget {
  const SettlementApproval({super.key, required this.ledger, required this.settlement});

  final Ledger ledger;
  final Settlement settlement;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> decide(bool accept) =>
        ref.read(repositoryProvider).decideSettlement(settlement.id, accept: accept);
    final sender = ledger.member(settlement.from);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar.member(sender),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  sender.isGuest
                      ? '${sender.name} adına sana ${formatMoney(settlement.amount, ledger.group.currency)} ödendiği bildirildi.'
                      : '${sender.name} sana ${formatMoney(settlement.amount, ledger.group.currency)} gönderdiğini söylüyor.',
                  style: context.text.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionButton('Aldım, onayla', onPressed: () => decide(true)),
              ActionButton('Almadım', style: ActionStyle.text, onPressed: () => decide(false)),
            ],
          ),
        ],
      ),
    );
  }
}

class ExpenseTile extends StatelessWidget {
  const ExpenseTile({super.key, required this.ledger, required this.expense, required this.userId});

  final Ledger ledger;
  final Expense expense;
  final String userId;

  @override
  Widget build(BuildContext context) {
    final payer = expense.paidBy == userId ? 'sen ödedin' : '${ledger.member(expense.paidBy).name} ödedi';
    final share = expense.baseShareOf(userId);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: Icon(categoryIcons[expense.categoryId], color: context.scheme.primary),
      title: Text(expense.title, style: context.text.titleSmall),
      subtitle: Text('${formatDay(expense.spentOn)}, $payer'),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(formatMoney(expense.amount, expense.currency), style: context.text.titleSmall),
          Text(
            share == 0 ? 'payın yok' : 'payın ${formatMoney(share, ledger.group.currency)}',
            style: context.text.labelSmall?.copyWith(color: context.scheme.onSurfaceVariant),
          ),
        ],
      ),
      onTap: () => context.push('/groups/${ledger.group.id}/expenses/${expense.id}'),
    );
  }
}
