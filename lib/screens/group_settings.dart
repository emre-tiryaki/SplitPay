import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/models.dart';
import '../state.dart';
import '../ui/widgets.dart';
import 'group_start.dart';

class GroupSettingsScreen extends ConsumerStatefulWidget {
  const GroupSettingsScreen({super.key, required this.ledger});

  final Ledger ledger;

  @override
  ConsumerState<GroupSettingsScreen> createState() => _GroupSettingsScreenState();
}

class _GroupSettingsScreenState extends ConsumerState<GroupSettingsScreen> {
  late final _name = TextEditingController(text: widget.ledger.group.name);
  late String _icon = widget.ledger.group.icon;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      showMessage(context, 'Gruba bir ad ver.');
      return;
    }
    await ref.read(repositoryProvider).updateGroup(widget.ledger.group.id, _name.text.trim(), _icon);
    if (mounted) showMessage(context, 'Grup kaydedildi.');
  }

  Future<void> _leave(String userId) async {
    final confirmed = await confirm(
      context,
      title: 'Gruptan ayrılıyor musun?',
      body: 'Grubu artık göremezsin. Geri dönmek için yeni bir davet gerekir.',
      action: 'Gruptan ayrıl',
    );
    if (!confirmed || !mounted) return;
    final router = GoRouter.of(context);
    await ref.read(repositoryProvider).removeMember(widget.ledger.group.id, userId);
    router.go('/');
  }

  Future<void> _delete() async {
    final confirmed = await confirm(
      context,
      title: '“${widget.ledger.group.name}” silinsin mi?',
      body: 'Bütün harcamalar, ödemeler ve fişler herkes için silinir. Bu işlem geri alınamaz.',
      action: 'Grubu sil',
    );
    if (!confirmed || !mounted) return;
    final router = GoRouter.of(context);
    await ref.read(repositoryProvider).deleteGroup(widget.ledger.group.id);
    router.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(userIdProvider).valueOrNull ?? '';
    final role = widget.ledger.member(userId).role;
    return Scaffold(
      appBar: AppBar(title: const Text('Grup ayarları')),
      body: ListView(
        padding: pagePadding,
        children: [
          if (role.isManager) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _name,
              maxLength: 40,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Grup adı', counterText: ''),
            ),
            const SizedBox(height: 16),
            IconPicker(selected: _icon, onChanged: (icon) => setState(() => _icon = icon)),
            const SizedBox(height: 16),
            ActionButton('Değişiklikleri kaydet', onPressed: _save),
            const SizedBox(height: 16),
          ],
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.history),
            title: const Text('Grup geçmişi'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/groups/${widget.ledger.group.id}/history'),
          ),
          const Divider(),
          const SizedBox(height: 16),
          if (role == GroupRole.owner)
            ActionButton(
              'Grubu sil',
              style: ActionStyle.outlined,
              icon: Icons.delete_outline,
              onPressed: _delete,
            )
          else
            ActionButton(
              'Gruptan ayrıl',
              style: ActionStyle.outlined,
              icon: Icons.logout,
              onPressed: () => _leave(userId),
            ),
        ],
      ),
    );
  }
}
