import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/models.dart';
import '../domain/money.dart';
import '../domain/split.dart';
import '../state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

const _modeNames = {
  SplitMode.equal: 'Eşit',
  SplitMode.exact: 'Tutarla',
  SplitMode.percent: 'Yüzdeyle',
  SplitMode.shares: 'Payla',
};

class ExpenseFormScreen extends ConsumerStatefulWidget {
  const ExpenseFormScreen({super.key, required this.ledger, this.expense});

  final Ledger ledger;

  /// The expense being edited, or null for a new one.
  final Expense? expense;

  @override
  ConsumerState<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends ConsumerState<ExpenseFormScreen> {
  late final Expense? _old = widget.expense;
  late final _amount = TextEditingController(text: _old == null ? '' : editableAmount(_old.amount));
  late final _title = TextEditingController(text: _old?.title);
  late final _note = TextEditingController(text: _old?.note);

  /// Active members, plus anyone already on the expense who has since left.
  /// Read from the ledger each time, so a person added from this form shows up.
  List<Member> get _people => widget.ledger.members
      .where(
        (member) => member.active || (_old?.shares.any((share) => share.userId == member.userId) ?? false),
      )
      .toList();

  /// One input per person for the modes that need a number.
  final _inputs = <String, TextEditingController>{};
  late final Set<String> _included = _old == null
      ? {
          for (final person in _people)
            if (person.role.canWrite) person.userId,
        }
      : {for (final share in _old.shares) share.userId};

  late String _category = _old?.categoryId ?? 'food';
  late String _currency = _old?.currency ?? widget.ledger.group.currency;
  late String _paidBy = _old?.paidBy ?? ref.read(repositoryProvider).currentUserId!;
  late DateTime _spentOn = _old?.spentOn ?? _today;
  late SplitMode _mode = _old?.mode ?? SplitMode.equal;
  Future<double>? _rate;

  /// Problems stay quiet until the first attempt to save.
  bool _tried = false;

  DateTime get _today {
    final now = ref.read(nowProvider)();
    return DateTime(now.year, now.month, now.day);
  }

  bool get _isForeign => _currency != widget.ledger.group.currency;

  @override
  void initState() {
    super.initState();
    _loadRate();
  }

  @override
  void dispose() {
    for (final controller in [_amount, _title, _note, ..._inputs.values]) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _inputOf(String userId) =>
      _inputs.putIfAbsent(userId, () => TextEditingController(text: _oldInput(userId)));

  Future<void> _addPerson() async {
    final id = await addGuest(context, ref, widget.ledger.group.id);
    if (id == null || !mounted) return;
    setState(() {
      _included.add(id);
      if (_mode == SplitMode.shares) _inputOf(id).text = '1';
    });
  }

  String _oldInput(String userId) {
    final share = _old?.shares.where((share) => share.userId == userId).firstOrNull;
    if (share == null || _old!.mode == SplitMode.equal) return '';
    return _old.mode == SplitMode.shares ? '${share.weight}' : editableAmount(share.weight);
  }

  void _loadRate() {
    final old = _old;
    if (!_isForeign) {
      _rate = null;
    } else if (old != null && old.currency == _currency && old.spentOn == _spentOn) {
      _rate = Future.value(old.rate);
    } else {
      _rate = ref.read(repositoryProvider).rate(_currency, widget.ledger.group.currency, _spentOn)..ignore();
    }
  }

  void _changeMode(SplitMode mode) => setState(() {
    _mode = mode;
    // Numbers mean something else in every mode, so start over with sensible ones.
    for (final Member(:userId) in _people) {
      _inputOf(userId).text = mode == SplitMode.shares && _included.contains(userId) ? '1' : '';
    }
  });

  List<Member> get _participants => _mode == SplitMode.equal
      ? _people.where((person) => _included.contains(person.userId)).toList()
      : _people.where((person) => _weightOf(person.userId) > 0).toList();

  int _weightOf(String userId) {
    final text = _inputOf(userId).text;
    return switch (_mode) {
      SplitMode.equal => 1,
      SplitMode.exact || SplitMode.percent => parseHundredths(text) ?? 0,
      SplitMode.shares => int.tryParse(text) ?? 0,
    };
  }

  String? _problem(int amount, SplitResult result) {
    if (amount == 0) return 'Harcamanın tutarını yaz.';
    if (_title.text.trim().isEmpty) return 'Ne için harcandığını yaz.';
    final missing = result.difference.abs();
    return switch (result.problem) {
      null => null,
      SplitProblem.noOne => 'Harcamayı en az bir kişiye bölüştür.',
      SplitProblem.amountsDontAddUp =>
        result.difference > 0
            ? 'Paylaşılmayan ${formatMoney(missing, _currency)} kaldı.'
            : 'Paylar tutarı ${formatMoney(missing, _currency)} aşıyor.',
      SplitProblem.percentsDontAddUp =>
        result.difference > 0
            ? 'Yüzdelerin toplamı 100 olmalı, %${editableAmount(missing)} eksik.'
            : 'Yüzdelerin toplamı 100 olmalı, %${editableAmount(missing)} fazla.',
    };
  }

  Future<void> _save(int amount, SplitResult result, List<Member> participants) async {
    setState(() => _tried = true);
    if (_problem(amount, result) != null) return;
    // The backend converts with a stored rate; this makes sure it exists.
    if (_isForeign) await _rate;
    await ref
        .read(repositoryProvider)
        .saveExpense(
          id: _old?.id,
          ExpenseDraft(
            groupId: widget.ledger.group.id,
            title: _title.text.trim(),
            categoryId: _category,
            amount: amount,
            currency: _currency,
            mode: _mode,
            note: _note.text.trim(),
            spentOn: _spentOn,
            paidBy: _paidBy,
            shares: [
              for (final (index, person) in participants.indexed)
                (userId: person.userId, weight: _weightOf(person.userId), share: result.shares[index]),
            ],
          ),
        );
    if (!mounted) return;
    showMessage(context, 'Harcama kaydedildi.');
    context.pop();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _spentOn,
      firstDate: DateTime(2000),
      lastDate: _today,
    );
    if (picked == null) return;
    setState(() {
      _spentOn = picked;
      _loadRate();
    });
  }

  @override
  Widget build(BuildContext context) {
    final amount = parseHundredths(_amount.text) ?? 0;
    final participants = _participants;
    final result = split(_mode, amount, [for (final person in participants) _weightOf(person.userId)]);
    final shareOf = {
      if (result.problem == null)
        for (final (index, person) in participants.indexed) person.userId: result.shares[index],
    };

    return FormPage(
      title: _old == null ? 'Harcama ekle' : 'Harcamayı düzenle',
      note: _tried ? _problem(amount, result) : null,
      action: ActionButton('Harcamayı kaydet', onPressed: () => _save(amount, result, participants)),
      children: [
        _amountRow(context),
        if (_isForeign) _rateLine(context, amount),
        const SizedBox(height: 20),
        TextField(
          controller: _title,
          maxLength: 80,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Ne için?', hintText: 'Akşam yemeği', counterText: ''),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final MapEntry(key: id, value: name) in categories.entries)
              ChoiceChip(
                label: Text(name),
                selected: id == _category,
                onSelected: (_) => setState(() => _category = id),
              ),
          ],
        ),
        const SizedBox(height: 20),
        DropdownButtonFormField<String>(
          initialValue: _paidBy,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Kim ödedi?'),
          items: [
            for (final person in widget.ledger.members)
              if (person.active || person.userId == _paidBy)
                DropdownMenuItem(value: person.userId, child: Text(person.name)),
          ],
          onChanged: (value) => setState(() => _paidBy = value!),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _pickDate,
          icon: const Icon(Icons.calendar_today_outlined, size: 20),
          label: Text(_spentOn == _today ? 'Bugün' : formatFullDay(_spentOn)),
        ),
        const SectionTitle('Nasıl bölüşülsün?'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final MapEntry(key: mode, value: name) in _modeNames.entries)
              ChoiceChip(label: Text(name), selected: mode == _mode, onSelected: (_) => _changeMode(mode)),
          ],
        ),
        const SizedBox(height: 8),
        for (final person in _people) ...[
          _PersonRow(
            person: person,
            mode: _mode,
            currency: _currency,
            included: _included.contains(person.userId),
            input: _inputOf(person.userId),
            share: shareOf[person.userId],
            onToggle: (value) =>
                setState(() => value ? _included.add(person.userId) : _included.remove(person.userId)),
            onInput: () => setState(() {}),
          ),
          const Divider(),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _addPerson,
            icon: const Icon(Icons.person_add_alt_outlined),
            label: const Text('Kişi ekle'),
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _note,
          maxLength: 500,
          minLines: 2,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Not (isteğe bağlı)', counterText: ''),
        ),
      ],
    );
  }

  Widget _amountRow(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: TextField(
          key: const Key('amount'),
          controller: _amount,
          autofocus: _old == null,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: const [DecimalFormatter()],
          style: context.text.displaySmall,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            filled: false,
            hintText: '0',
            contentPadding: const EdgeInsets.symmetric(vertical: 4),
            border: UnderlineInputBorder(borderSide: BorderSide(color: context.scheme.outline)),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: context.scheme.outline)),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: context.scheme.primary, width: 2),
            ),
          ),
        ),
      ),
      const SizedBox(width: 12),
      DropdownButton<String>(
        value: _currency,
        style: context.text.titleMedium?.copyWith(color: context.scheme.onSurface),
        items: [
          for (final MapEntry(key: code, value: symbol) in currencySymbols.entries)
            DropdownMenuItem(value: code, child: Text('$symbol  $code')),
        ],
        onChanged: (value) => setState(() {
          _currency = value!;
          _loadRate();
        }),
      ),
    ],
  );

  Widget _rateLine(BuildContext context, int amount) => FutureBuilder(
    future: _rate,
    builder: (context, snapshot) {
      final base = widget.ledger.group.currency;
      final rate = snapshot.data;
      final waiting = snapshot.connectionState != ConnectionState.done;
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                waiting
                    ? 'Kur alınıyor…'
                    : rate == null
                    ? 'Bu tarih için kur alınamadı.'
                    : '${formatMoney((amount * rate).round(), base)} olarak işlenir. '
                          '${formatDay(_spentOn)} kuru: 1 $_currency = ${formatRate(rate)} $base',
                style: context.text.bodySmall?.copyWith(
                  color: !waiting && rate == null ? context.scheme.error : context.scheme.onSurfaceVariant,
                ),
              ),
            ),
            if (!waiting && rate == null)
              TextButton(onPressed: () => setState(_loadRate), child: const Text('Yeniden dene')),
          ],
        ),
      );
    },
  );
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({
    required this.person,
    required this.mode,
    required this.currency,
    required this.included,
    required this.input,
    required this.share,
    required this.onToggle,
    required this.onInput,
  });

  final Member person;
  final SplitMode mode;
  final String currency;
  final bool included;
  final TextEditingController input;
  final int? share;
  final ValueChanged<bool> onToggle;
  final VoidCallback onInput;

  @override
  Widget build(BuildContext context) {
    final shareText = share == null ? null : formatMoney(share!, currency);
    if (mode == SplitMode.equal) {
      return CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        value: included,
        onChanged: (value) => onToggle(value!),
        secondary: Avatar.member(person),
        title: Text(person.name),
        subtitle: shareText == null ? null : Text(shareText),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Avatar.member(person),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(person.name, style: context.text.bodyLarge),
                if (mode != SplitMode.exact && shareText != null)
                  Text(
                    shareText,
                    style: context.text.bodySmall?.copyWith(color: context.scheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 128,
            child: Semantics(
              label: person.name,
              child: TextField(
                key: Key('input-${person.userId}'),
                controller: input,
                textAlign: TextAlign.end,
                keyboardType: TextInputType.numberWithOptions(decimal: mode != SplitMode.shares),
                inputFormatters: [
                  switch (mode) {
                    SplitMode.shares => FilteringTextInputFormatter.allow(RegExp(r'^\d{0,3}')),
                    SplitMode.percent => const DecimalFormatter(integerDigits: 3),
                    _ => const DecimalFormatter(),
                  },
                ],
                onChanged: (_) => onInput(),
                decoration: InputDecoration(
                  hintText: '0',
                  suffixText: switch (mode) {
                    SplitMode.shares => 'pay',
                    SplitMode.percent => '%',
                    _ => currencySymbols[currency],
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
