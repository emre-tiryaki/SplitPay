import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/models.dart';
import '../domain/money.dart';
import '../state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key, required this.ledger});

  final Ledger ledger;

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  late DateTime _month = _currentMonth;

  DateTime get _currentMonth {
    final now = ref.read(nowProvider)();
    return DateTime(now.year, now.month);
  }

  void _move(int months) => setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    final currency = ledger.group.currency;
    final expenses = ledger.expenses.where(
      (expense) => expense.spentOn.year == _month.year && expense.spentOn.month == _month.month,
    );
    final byCategory = <String, int>{for (final id in ledger.budgets.keys) id: 0};
    final byPayer = <String, int>{};
    var total = 0;
    for (final expense in expenses) {
      total += expense.baseAmount;
      byCategory.update(
        expense.categoryId,
        (sum) => sum + expense.baseAmount,
        ifAbsent: () => expense.baseAmount,
      );
      byPayer.update(expense.paidBy, (sum) => sum + expense.baseAmount, ifAbsent: () => expense.baseAmount);
    }
    List<MapEntry<String, int>> ranked(Map<String, int> sums) =>
        sums.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final canManage = ledger.member(ref.watch(userIdProvider).valueOrNull ?? '').role.isManager;

    return Scaffold(
      appBar: AppBar(title: const Text('İstatistik')),
      body: ListView(
        padding: pagePadding,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Önceki ay',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _move(-1),
              ),
              Expanded(
                child: Text(
                  formatMonth(_month),
                  textAlign: TextAlign.center,
                  style: context.text.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Sonraki ay',
                icon: const Icon(Icons.chevron_right),
                onPressed: _month.isBefore(_currentMonth) ? () => _move(1) : null,
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(formatMoney(total, currency), style: context.text.displaySmall),
          ),
          SectionTitle(
            'Kategoriler',
            action: canManage
                ? TextButton(
                    onPressed: () => context.push('/groups/${ledger.group.id}/budgets'),
                    child: const Text('Bütçeleri düzenle'),
                  )
                : null,
          ),
          if (byCategory.isEmpty) Text('Bu ay harcama yok.', style: context.text.bodyMedium),
          for (final MapEntry(key: id, value: spent) in ranked(byCategory))
            _Bar(
              label: categories[id]!,
              icon: categoryIcons[id],
              amount: spent,
              total: total,
              budget: ledger.budgets[id],
              currency: currency,
            ),
          if (byPayer.isNotEmpty) ...[
            const SectionTitle('Kim ne kadar ödedi?'),
            for (final MapEntry(key: id, value: paid) in ranked(byPayer))
              _Bar(label: ledger.member(id).name, amount: paid, total: total, currency: currency),
          ],
        ],
      ),
    );
  }
}

/// Share of the month's total, or of the budget when there is one.
class _Bar extends StatelessWidget {
  const _Bar({
    required this.label,
    required this.amount,
    required this.total,
    required this.currency,
    this.icon,
    this.budget,
  });

  final String label;
  final int amount;
  final int total;
  final String currency;
  final IconData? icon;
  final int? budget;

  @override
  Widget build(BuildContext context) {
    final limit = budget ?? total;
    final over = budget != null && amount > budget!;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: context.scheme.primary),
                  const SizedBox(width: 8),
                ],
                Expanded(child: Text(label, style: context.text.bodyLarge)),
                const SizedBox(width: 8),
                Text(formatMoney(amount, currency), style: context.text.titleSmall),
              ],
            ),
            const SizedBox(height: 8),
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: limit == 0 ? 0 : (amount / limit).clamp(0, 1).toDouble(),
                minHeight: 8,
                borderRadius: BorderRadius.circular(2),
                color: over ? context.split.owe : context.scheme.primary,
                backgroundColor: context.scheme.outlineVariant,
              ),
            ),
            if (budget case final budget?) ...[
              const SizedBox(height: 4),
              Text(
                over
                    ? 'Bütçe ${formatMoney(amount - budget, currency)} aşıldı'
                    : 'Bütçeden ${formatMoney(budget - amount, currency)} kaldı',
                style: context.text.bodySmall?.copyWith(
                  color: over ? context.split.owe : context.scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key, required this.ledger});

  final Ledger ledger;

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  late final _inputs = {
    for (final id in categories.keys)
      id: TextEditingController(
        text: switch (widget.ledger.budgets[id]) {
          null => '',
          final amount => editableAmount(amount),
        },
      ),
  };

  @override
  void dispose() {
    for (final input in _inputs.values) {
      input.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final repository = ref.read(repositoryProvider);
    for (final MapEntry(key: id, value: input) in _inputs.entries) {
      final parsed = parseHundredths(input.text) ?? 0;
      final amount = parsed == 0 ? null : parsed;
      if (amount != widget.ledger.budgets[id]) await repository.setBudget(widget.ledger.group.id, id, amount);
    }
    if (!mounted) return;
    showMessage(context, 'Bütçeler kaydedildi.');
    context.pop();
  }

  @override
  Widget build(BuildContext context) => FormPage(
    title: 'Aylık bütçeler',
    action: ActionButton('Bütçeleri kaydet', onPressed: _save),
    children: [
      Text('Sınır koymak istemediğin kategoriyi boş bırak.', style: context.text.bodyMedium),
      for (final MapEntry(key: id, value: name) in categories.entries) ...[
        const SizedBox(height: 16),
        AmountField(controller: _inputs[id]!, currency: widget.ledger.group.currency, label: name),
      ],
    ],
  );
}
