import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/models.dart';
import '../domain/money.dart';
import '../state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class IconPicker extends StatelessWidget {
  const IconPicker({super.key, required this.selected, required this.onChanged});

  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final MapEntry(key: id, value: icon) in groupIcons.entries)
        ChoiceChip(
          avatar: Icon(
            icon,
            size: 20,
            color: id == selected ? context.scheme.onPrimary : context.scheme.primary,
          ),
          label: Text(groupIconNames[id]!),
          selected: id == selected,
          onSelected: (_) => onChanged(id),
        ),
    ],
  );
}

class NewGroupScreen extends ConsumerStatefulWidget {
  const NewGroupScreen({super.key});

  @override
  ConsumerState<NewGroupScreen> createState() => _NewGroupScreenState();
}

class _NewGroupScreenState extends ConsumerState<NewGroupScreen> {
  final _name = TextEditingController();
  final _guest = TextEditingController();
  final _guests = <String>[];
  String _icon = 'group';
  String _currency = 'TRY';
  String? _problem;

  @override
  void dispose() {
    _name.dispose();
    _guest.dispose();
    super.dispose();
  }

  void _addGuest() {
    final name = _guest.text.trim();
    if (name.isEmpty) return;
    setState(() {
      if (_guests.any((guest) => nameKey(guest) == nameKey(name))) {
        _problem = '$name zaten listede.';
      } else {
        _guests.add(name);
        _guest.clear();
        _problem = null;
      }
    });
  }

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _problem = 'Gruba bir ad ver.');
      return;
    }
    // A name that was typed but not added yet still counts.
    _addGuest();
    if (_problem != null) return;
    final id = await ref
        .read(repositoryProvider)
        .createGroup(_name.text.trim(), _icon, _currency, guests: _guests);
    if (mounted) context.pushReplacement('/groups/$id');
  }

  @override
  Widget build(BuildContext context) => FormPage(
    title: 'Grup kur',
    note: _problem,
    action: ActionButton('Grubu kur', onPressed: _submit),
    children: [
      const SizedBox(height: 8),
      TextField(
        controller: _name,
        maxLength: 40,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: 'Grup adı', hintText: 'Kaş tatili', counterText: ''),
        onChanged: (_) => setState(() => _problem = null),
      ),
      const SectionTitle('Kimler var?'),
      Text(
        'Adlarını yazman yeter, hesap açmaları gerekmez. Sonradan da ekleyebilirsin.',
        style: context.text.bodySmall?.copyWith(color: context.scheme.onSurfaceVariant),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _guest,
        maxLength: maxNameLength,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: 'Kişinin adı',
          counterText: '',
          suffixIcon: IconButton(tooltip: 'Listeye ekle', icon: const Icon(Icons.add), onPressed: _addGuest),
        ),
        onChanged: (_) => setState(() => _problem = null),
        // Keeps the keyboard open for the next name.
        onEditingComplete: _addGuest,
      ),
      if (_guests.isNotEmpty) ...[
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final guest in _guests)
              InputChip(
                label: Text(guest),
                deleteButtonTooltipMessage: '$guest adını çıkar',
                onDeleted: () => setState(() => _guests.remove(guest)),
              ),
          ],
        ),
      ],
      const SectionTitle('Simge'),
      IconPicker(selected: _icon, onChanged: (icon) => setState(() => _icon = icon)),
      const SectionTitle('Para birimi'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final MapEntry(key: code, value: symbol) in currencySymbols.entries)
            ChoiceChip(
              label: Text('$symbol  $code'),
              selected: code == _currency,
              onSelected: (_) => setState(() => _currency = code),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Text(
        'Hesap bu para biriminde tutulur ve sonradan değişmez. Başka para birimiyle harcama ekleyebilirsin.',
        style: context.text.bodySmall?.copyWith(color: context.scheme.onSurfaceVariant),
      ),
    ],
  );
}

class JoinGroupScreen extends ConsumerStatefulWidget {
  const JoinGroupScreen({super.key});

  @override
  ConsumerState<JoinGroupScreen> createState() => _JoinGroupScreenState();
}

class _JoinGroupScreenState extends ConsumerState<JoinGroupScreen> {
  final _code = TextEditingController();
  String? _problem;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_code.text.trim().length != 8) {
      setState(() => _problem = 'Davet kodu 8 karakterdir.');
      return;
    }
    final id = await ref.read(repositoryProvider).acceptInvite(_code.text);
    if (mounted) context.pushReplacement('/groups/$id');
  }

  @override
  Widget build(BuildContext context) => FormPage(
    title: 'Gruba katıl',
    note: _problem,
    action: ActionButton('Gruba katıl', onPressed: _submit),
    children: [
      Text('Grubun sahibinden veya yöneticisinden bir davet kodu iste.', style: context.text.bodyMedium),
      const SizedBox(height: 16),
      TextField(
        controller: _code,
        maxLength: 8,
        autocorrect: false,
        textCapitalization: TextCapitalization.characters,
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]'))],
        style: context.text.headlineMedium?.copyWith(letterSpacing: 3),
        decoration: const InputDecoration(labelText: 'Davet kodu', counterText: ''),
        onChanged: (_) => setState(() => _problem = null),
      ),
    ],
  );
}
