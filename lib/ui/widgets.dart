import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/repository.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../state.dart';
import 'theme.dart';

/// Mirrors the check on `profiles.full_name`.
const maxNameLength = 60;

const pagePadding = EdgeInsets.fromLTRB(20, 8, 20, 32);

String formatDay(DateTime date) => DateFormat('d MMMM', 'tr_TR').format(date);
String formatFullDay(DateTime date) => DateFormat('d MMMM y', 'tr_TR').format(date);
String formatMonth(DateTime date) => DateFormat('MMMM y', 'tr_TR').format(date);
String formatMoment(DateTime date) => DateFormat('d MMM HH:mm', 'tr_TR').format(date);

const groupIcons = {
  'group': Icons.groups_2_outlined,
  'home': Icons.home_outlined,
  'beach': Icons.beach_access_outlined,
  'trip': Icons.luggage_outlined,
  'food': Icons.restaurant_outlined,
  'work': Icons.laptop_mac_outlined,
  'party': Icons.celebration_outlined,
  'sport': Icons.sports_soccer_outlined,
};

const groupIconNames = {
  'group': 'Grup',
  'home': 'Ev',
  'beach': 'Plaj',
  'trip': 'Gezi',
  'food': 'Yemek',
  'work': 'İş',
  'party': 'Kutlama',
  'sport': 'Spor',
};

const categoryIcons = {
  'food': Icons.restaurant_outlined,
  'groceries': Icons.shopping_basket_outlined,
  'home': Icons.key_outlined,
  'bills': Icons.receipt_long_outlined,
  'transport': Icons.directions_car_outlined,
  'lodging': Icons.bed_outlined,
  'fun': Icons.confirmation_number_outlined,
  'other': Icons.more_horiz,
};

const roleNames = {
  GroupRole.owner: 'Sahip',
  GroupRole.admin: 'Yönetici',
  GroupRole.member: 'Üye',
  GroupRole.viewer: 'İzleyici',
};

/// Says in words what the sign of a balance means.
String balanceLabel(int amount) => amount == 0 ? 'hesap kapalı' : (amount > 0 ? 'alacaklı' : 'borçlu');

void showMessage(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));

String errorText(Object error) =>
    error is AppException ? error.message : 'Beklenmeyen bir sorun oluştu. Yeniden dene.';

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
        ],
      ),
    ) ??
    false;

/// Asks for a person's name. Null when cancelled.
Future<String?> askName(
  BuildContext context, {
  required String title,
  required String action,
  String initial = '',
}) => showDialog<String>(
  context: context,
  builder: (_) => _NameDialog(title: title, action: action, initial: initial),
);

/// Asks for a name and adds that person to the group. Null when cancelled or refused.
Future<String?> addGuest(BuildContext context, WidgetRef ref, String groupId) async {
  final name = await askName(context, title: 'Kişi ekle', action: 'Ekle');
  if (name == null || !context.mounted) return null;
  try {
    return await ref.read(repositoryProvider).addGuest(groupId, name);
  } on Exception catch (error) {
    if (context.mounted) showMessage(context, errorText(error));
    return null;
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.action, required this.initial});

  final String title;
  final String action;
  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.initial);
  String? _problem;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    name.isEmpty ? setState(() => _problem = 'Bir ad yaz.') : Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      key: const Key('person-name'),
      controller: _name,
      autofocus: true,
      maxLength: maxNameLength,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: 'Ad',
        helperText: 'Hesap açması gerekmez.',
        errorText: _problem,
        counterText: '',
      ),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
      FilledButton(onPressed: _submit, child: Text(widget.action)),
    ],
  );
}

enum ActionStyle { filled, outlined, text }

/// A button that runs an async action once at a time and reports failures.
class ActionButton extends StatefulWidget {
  const ActionButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.style = ActionStyle.filled,
    this.icon,
  });

  final String label;
  final Future<void> Function() onPressed;
  final ActionStyle style;
  final IconData? icon;

  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  bool _busy = false;

  Future<void> _run() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onPressed();
    } on Exception catch (error) {
      if (mounted) showMessage(context, errorText(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = _busy ? null : _run;
    final label = Text(widget.label, textAlign: TextAlign.center);
    final icon = _busy
        ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
        : (widget.icon == null ? null : Icon(widget.icon));
    return switch (widget.style) {
      ActionStyle.filled => FilledButton.icon(onPressed: onPressed, icon: icon, label: label),
      ActionStyle.outlined => OutlinedButton.icon(onPressed: onPressed, icon: icon, label: label),
      ActionStyle.text => TextButton.icon(onPressed: onPressed, icon: icon, label: label),
    };
  }
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, required this.color, this.radius = 20});

  Avatar.member(Member member, {Key? key, double radius = 20})
    : this(key: key, name: member.name, color: member.color, radius: radius);

  final String name;
  final int color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final words = name.trim().split(RegExp(r'\s+'));
    final initials = [
      words.first,
      if (words.length > 1) words.last,
    ].map((word) => word.characters.firstOrNull ?? '').join();
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: avatarColors[color % avatarColors.length],
        child: Text(
          initials,
          textScaler: TextScaler.noScaling,
          style: TextStyle(color: Colors.white, fontSize: radius * .72, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 6),
    child: Row(
      children: [
        Expanded(
          child: Semantics(header: true, child: Text(text, style: context.text.titleMedium)),
        ),
        ?action,
      ],
    ),
  );
}

/// An empty or failed state: what happened, and what to do next.
class Guidance extends StatelessWidget {
  const Guidance({super.key, required this.title, required this.body, this.action});

  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: context.text.titleLarge, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(
            body,
            textAlign: TextAlign.center,
            style: context.text.bodyMedium?.copyWith(color: context.scheme.onSurfaceVariant),
          ),
          if (action case final action?) ...[const SizedBox(height: 20), action],
        ],
      ),
    ),
  );
}

class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.builder, required this.onRetry});

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => value.when(
    skipLoadingOnReload: true,
    // A failed background refresh should not replace data that is already on screen.
    skipError: value.hasValue,
    data: builder,
    loading: () => const Center(child: CircularProgressIndicator()),
    error: (error, _) => Guidance(
      title: 'Yüklenemedi',
      body: errorText(error),
      action: OutlinedButton(onPressed: onRetry, child: const Text('Yeniden dene')),
    ),
  );
}

/// Supplies a group's current data to a screen, wherever it was opened from.
class LedgerLoader extends ConsumerWidget {
  const LedgerLoader({super.key, required this.groupId, required this.builder});

  final String groupId;
  final Widget Function(Ledger ledger) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(ledgerProvider(groupId));
    if (value.valueOrNull case final ledger?) return builder(ledger);
    return Scaffold(
      appBar: AppBar(),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(ledgersProvider),
        builder: (_) => const Guidance(
          title: 'Bu gruba erişimin yok',
          body: 'Grup silinmiş veya sen gruptan ayrılmış olabilirsin.',
        ),
      ),
    );
  }
}

/// Accepts digits and one decimal comma; a typed dot becomes a comma.
class DecimalFormatter extends TextInputFormatter {
  const DecimalFormatter({this.integerDigits = 9, this.decimals = 2});

  final int integerDigits;
  final int decimals;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text.replaceAll('.', ',');
    final fraction = decimals == 0 ? '' : '(,\\d{0,$decimals})?';
    if (text.isNotEmpty && !RegExp('^\\d{1,$integerDigits}$fraction\$').hasMatch(text)) return oldValue;
    return newValue.copyWith(text: text);
  }
}

class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.controller,
    required this.currency,
    this.label,
    this.onChanged,
    this.helper,
    this.error,
  });

  final TextEditingController controller;
  final String currency;
  final String? label;
  final ValueChanged<String>? onChanged;
  final String? helper;
  final String? error;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: const [DecimalFormatter()],
    decoration: InputDecoration(
      labelText: label,
      hintText: '0',
      suffixText: currencySymbols[currency],
      helperText: helper,
      errorText: error,
    ),
  );
}

/// Scrollable form body with its main action pinned under it.
class FormPage extends StatelessWidget {
  const FormPage({super.key, required this.title, required this.children, required this.action, this.note});

  final String title;
  final List<Widget> children;
  final Widget action;

  /// Shown above the action, usually what still needs fixing.
  final String? note;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: ListView(padding: pagePadding, children: children),
    bottomNavigationBar: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (note case final note?)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Semantics(
                  liveRegion: true,
                  child: Text(note, style: context.text.bodySmall?.copyWith(color: context.scheme.error)),
                ),
              ),
            action,
          ],
        ),
      ),
    ),
  );
}
