import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models.dart';
import '../state.dart';
import '../ui/widgets.dart';
import 'group_detail.dart';

class ExpenseSearchScreen extends ConsumerStatefulWidget {
  const ExpenseSearchScreen({super.key, required this.ledger});

  final Ledger ledger;

  @override
  ConsumerState<ExpenseSearchScreen> createState() => _ExpenseSearchScreenState();
}

class _ExpenseSearchScreenState extends ConsumerState<ExpenseSearchScreen> {
  final _text = TextEditingController();
  String? _category;
  String? _paidBy;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _clear() => setState(() {
    _text.clear();
    _category = null;
    _paidBy = null;
  });

  Widget _filter(
    String key,
    String label,
    String? value,
    Map<String, String> options,
    ValueChanged<String?> onChanged,
  ) => InputDecorator(
    decoration: InputDecoration(labelText: label),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String?>(
        key: Key(key),
        value: value,
        isExpanded: true,
        isDense: true,
        items: [
          const DropdownMenuItem(child: Text('Hepsi')),
          for (final MapEntry(key: id, value: name) in options.entries)
            DropdownMenuItem(
              value: id,
              child: Text(name, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (value) => setState(() => onChanged(value)),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    final userId = ref.watch(userIdProvider).valueOrNull ?? '';
    final query = nameKey(_text.text);
    final found = [
      for (final expense in ledger.expenses)
        if ((_category == null || expense.categoryId == _category) &&
            (_paidBy == null || expense.paidBy == _paidBy) &&
            (nameKey(expense.title).contains(query) || nameKey(expense.note).contains(query)))
          expense,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Harcama ara')),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            sliver: SliverList.list(
              children: [
                TextField(
                  controller: _text,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    labelText: 'Başlık veya not',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _filter(
                        'category',
                        'Kategori',
                        _category,
                        categories,
                        (value) => _category = value,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _filter('payer', 'Ödeyen', _paidBy, {
                        for (final member in ledger.members) member.userId: member.name,
                      }, (value) => _paidBy = value),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (found.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Guidance(
                title: 'Eşleşen harcama yok',
                body: 'Aramayı kısalt veya filtreleri kaldır.',
                action: OutlinedButton(onPressed: _clear, child: const Text('Filtreleri temizle')),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              sliver: SliverList.separated(
                itemCount: found.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (_, index) => ExpenseTile(ledger: ledger, expense: found[index], userId: userId),
              ),
            ),
        ],
      ),
    );
  }
}
