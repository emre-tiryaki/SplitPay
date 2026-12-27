import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/demo_repository.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(repositoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: AsyncView(
        value: ref.watch(profileProvider),
        onRetry: () => ref.invalidate(profileProvider),
        builder: (profile) => ListView(
          padding: pagePadding,
          children: [
            Row(
              children: [
                Avatar(name: profile.name, color: profile.color, radius: 32),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(profile.name, style: context.text.titleLarge),
                      Text(
                        repository.isDemo ? 'Demo hesabı' : profile.email,
                        style: context.text.bodyMedium?.copyWith(color: context.scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.badge_outlined),
              title: const Text('Profili düzenle'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/profile/edit'),
            ),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.account_balance_outlined),
              title: const Text('IBAN’larım'),
              subtitle: const Text('Borçlular ödeme yaparken görür'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/profile/ibans'),
            ),
            const Divider(),
            if (repository is DemoRepository) ...[
              const SectionTitle('Demoyu başka biri olarak gör'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final MapEntry(key: id, value: name) in repository.people.entries)
                    ChoiceChip(
                      label: Text(name),
                      selected: id == profile.id,
                      onSelected: (_) => repository.actAs(id),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            ActionButton(
              repository.isDemo ? 'Demodan çık' : 'Çıkış yap',
              style: ActionStyle.outlined,
              icon: Icons.logout,
              onPressed: repository.signOut,
            ),
          ],
        ),
      ),
    );
  }
}

class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(profileProvider);
    if (value.valueOrNull case final profile?) return _EditProfileForm(profile: profile);
    return Scaffold(
      appBar: AppBar(),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(profileProvider),
        builder: (_) => const SizedBox.shrink(),
      ),
    );
  }
}

class _EditProfileForm extends ConsumerStatefulWidget {
  const _EditProfileForm({required this.profile});

  final Profile profile;

  @override
  ConsumerState<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends ConsumerState<_EditProfileForm> {
  late final _name = TextEditingController(text: widget.profile.name);
  late int _color = widget.profile.color;
  String? _problem;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _problem = 'Adını yaz.');
      return;
    }
    await ref.read(repositoryProvider).updateProfile(_name.text.trim(), _color);
    if (!mounted) return;
    showMessage(context, 'Profil kaydedildi.');
    context.pop();
  }

  @override
  Widget build(BuildContext context) => FormPage(
    title: 'Profili düzenle',
    note: _problem,
    action: ActionButton('Profili kaydet', onPressed: _save),
    children: [
      Center(
        child: Avatar(name: _name.text, color: _color, radius: 44),
      ),
      const SizedBox(height: 20),
      TextField(
        controller: _name,
        maxLength: 60,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Ad soyad', counterText: ''),
        onChanged: (_) => setState(() => _problem = null),
      ),
      const SectionTitle('Renk'),
      Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final (index, color) in avatarColors.indexed)
            IconButton(
              tooltip: 'Renk ${index + 1}',
              isSelected: index == _color,
              onPressed: () => setState(() => _color = index),
              icon: CircleAvatar(backgroundColor: color, radius: 18),
              selectedIcon: CircleAvatar(
                backgroundColor: color,
                radius: 18,
                child: const Icon(Icons.check, color: Colors.white, size: 20),
              ),
            ),
        ],
      ),
    ],
  );
}

class PaymentMethodsScreen extends ConsumerStatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  ConsumerState<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends ConsumerState<PaymentMethodsScreen> {
  final _label = TextEditingController();
  final _iban = TextEditingController();
  String? _problem;

  @override
  void dispose() {
    _label.dispose();
    _iban.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final iban = _iban.text.replaceAll(' ', '').toUpperCase();
    final problem = _label.text.trim().isEmpty
        ? 'Hesaba bir ad ver.'
        : isValidTrIban(iban)
        ? null
        : 'IBAN hatalı görünüyor. TR ile başlayan 26 karakteri kontrol et.';
    setState(() => _problem = problem);
    if (problem != null) return;
    await ref.read(repositoryProvider).addPaymentMethod(_label.text.trim(), iban);
    _label.clear();
    _iban.clear();
  }

  Future<void> _delete(PaymentMethod method) async {
    final confirmed = await confirm(
      context,
      title: '“${method.label}” silinsin mi?',
      body: 'Borçluların bu IBAN’ı artık göremez.',
      action: 'IBAN’ı sil',
    );
    if (!confirmed) return;
    try {
      await ref.read(repositoryProvider).deletePaymentMethod(method.id);
    } on Exception catch (error) {
      if (mounted) showMessage(context, errorText(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(userIdProvider).valueOrNull ?? '';
    return FormPage(
      title: 'IBAN’larım',
      note: _problem,
      action: ActionButton('IBAN ekle', onPressed: _add),
      children: [
        Text('Ortak grubun olan herkes bu listeyi görebilir.', style: context.text.bodyMedium),
        const SizedBox(height: 8),
        AsyncView(
          value: ref.watch(paymentMethodsProvider(userId)),
          onRetry: () => ref.invalidate(paymentMethodsProvider(userId)),
          builder: (methods) => Column(
            children: [
              for (final method in methods)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(method.label),
                  subtitle: Text(formatIban(method.iban)),
                  trailing: IconButton(
                    tooltip: '${method.label} hesabını sil',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(method),
                  ),
                ),
            ],
          ),
        ),
        const SectionTitle('Yeni IBAN'),
        const SizedBox(height: 8),
        TextField(
          controller: _label,
          maxLength: 40,
          decoration: const InputDecoration(labelText: 'Hesap adı', hintText: 'Maaş hesabı', counterText: ''),
          onChanged: (_) => setState(() => _problem = null),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _iban,
          autocorrect: false,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9 ]')),
            LengthLimitingTextInputFormatter(34),
          ],
          decoration: const InputDecoration(labelText: 'IBAN', hintText: 'TR00 0000 0000 0000 0000 0000 00'),
          onChanged: (_) => setState(() => _problem = null),
        ),
      ],
    );
  }
}
