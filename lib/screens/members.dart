import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/models.dart';
import '../state.dart';
import '../ui/slip.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class MembersScreen extends ConsumerWidget {
  const MembersScreen({super.key, required this.ledger});

  final Ledger ledger;

  Future<void> _apply(BuildContext context, WidgetRef ref, Member member, GroupRole? role) async {
    final repository = ref.read(repositoryProvider);
    final groupId = ledger.group.id;
    if (role == null || role == GroupRole.owner) {
      final confirmed = await confirm(
        context,
        title: role == null ? '${member.name} çıkarılsın mı?' : 'Sahiplik devredilsin mi?',
        body: role == null
            ? '${member.isGuest ? '' : 'Grubu artık göremez. '}Eski harcamalarda adı kalır.'
            : '${member.name} grubun sahibi olur, sen yönetici olursun. Bunu yalnızca o geri alabilir.',
        action: role == null ? 'Gruptan çıkar' : 'Sahipliği devret',
      );
      if (!confirmed) return;
    }
    try {
      if (role == null) {
        await repository.removeMember(groupId, member.userId);
      } else {
        await repository.setRole(groupId, member.userId, role);
      }
    } on Exception catch (error) {
      if (context.mounted) showMessage(context, errorText(error));
    }
  }

  Future<void> _rename(BuildContext context, WidgetRef ref, Member guest) async {
    final name = await askName(context, title: 'Adı değiştir', action: 'Kaydet', initial: guest.name);
    if (name == null) return;
    try {
      await ref.read(repositoryProvider).renameGuest(ledger.group.id, guest.userId, name);
    } on Exception catch (error) {
      if (context.mounted) showMessage(context, errorText(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(userIdProvider).valueOrNull ?? '';
    final mine = ledger.member(userId).role;
    return Scaffold(
      appBar: AppBar(title: const Text('Üyeler')),
      floatingActionButton: mine.isManager
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/groups/${ledger.group.id}/invite'),
              icon: const Icon(Icons.mail_outline),
              label: const Text('Davet et'),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 104),
        children: [
          for (final member in ledger.activeMembers) ...[
            _MemberTile(
              member: member,
              isMe: member.userId == userId,
              roles: [
                if (member.userId != userId && !member.isGuest)
                  for (final role in GroupRole.values)
                    if (role != member.role && mine.canChangeRole(member.role, role)) role,
              ],
              canRemove: member.userId != userId && mine.canRemove(member.role),
              onSelected: (role) => _apply(context, ref, member, role),
              onRename: member.isGuest && mine.isManager ? () => _rename(context, ref, member) : null,
            ),
            const Divider(),
          ],
          if (mine.canWrite) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => addGuest(context, ref, ledger.group.id),
              icon: const Icon(Icons.person_add_alt_outlined),
              label: const Text('Adıyla kişi ekle'),
            ),
          ],
          const SizedBox(height: 20),
          for (final line in const [
            'Sahip her şeyi yapar, sahipliği devredebilir.',
            'Yönetici üyeleri ve bütün harcamaları yönetir.',
            'Üye harcama ekler, yalnızca kendi eklediğini değiştirir.',
            'İzleyici yalnızca görür.',
            'Hesabı olmayan kişinin harcama ve ödemelerini diğerleri kaydeder.',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                line,
                style: context.text.bodySmall?.copyWith(color: context.scheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({
    required this.member,
    required this.isMe,
    required this.roles,
    required this.canRemove,
    required this.onSelected,
    this.onRename,
  });

  final Member member;
  final bool isMe;
  final List<GroupRole> roles;
  final bool canRemove;

  /// Null means "remove from the group".
  final ValueChanged<GroupRole?> onSelected;

  /// Only for people without an account.
  final VoidCallback? onRename;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: 4),
    leading: Avatar.member(member),
    title: Text(isMe ? '${member.name} (sen)' : member.name),
    subtitle: Text(member.isGuest ? 'Hesabı yok' : roleNames[member.role]!),
    trailing: roles.isEmpty && !canRemove && onRename == null
        ? null
        : PopupMenuButton<VoidCallback>(
            tooltip: '${member.name} için işlemler',
            onSelected: (action) => action(),
            itemBuilder: (_) => [
              for (final role in roles)
                PopupMenuItem(
                  value: () => onSelected(role),
                  child: Text(role == GroupRole.owner ? 'Sahipliği devret' : '${roleNames[role]} yap'),
                ),
              if (onRename case final onRename?)
                PopupMenuItem(value: onRename, child: const Text('Adı değiştir')),
              if (canRemove) PopupMenuItem(value: () => onSelected(null), child: const Text('Gruptan çıkar')),
            ],
          ),
  );
}

class InviteScreen extends ConsumerStatefulWidget {
  const InviteScreen({super.key, required this.ledger});

  final Ledger ledger;

  @override
  ConsumerState<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends ConsumerState<InviteScreen> {
  GroupRole _role = GroupRole.member;
  String? _code;

  Future<void> _create() async {
    final code = await ref.read(repositoryProvider).createInvite(widget.ledger.group.id, _role);
    if (mounted) setState(() => _code = code);
  }

  Future<void> _copy() async {
    await Clipboard.setData(
      ClipboardData(text: 'SplitPay’de “${widget.ledger.group.name}” grubuna katıl. Davet kodu: $_code'),
    );
    if (mounted) showMessage(context, 'Davet kopyalandı.');
  }

  @override
  Widget build(BuildContext context) => FormPage(
    title: 'Davet et',
    action: _code == null
        ? ActionButton('Davet kodu oluştur', onPressed: _create)
        : ActionButton('Daveti kopyala', icon: Icons.copy, onPressed: _copy),
    children: [
      Text('Katılan kişinin rolü', style: context.text.titleMedium),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          for (final role in const [GroupRole.member, GroupRole.viewer])
            ChoiceChip(
              label: Text(roleNames[role]!),
              selected: role == _role,
              onSelected: (_) => setState(() {
                _role = role;
                _code = null;
              }),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Text(
        _role == GroupRole.member ? 'Harcama ekler, ödeme kaydeder.' : 'Hesabı görür, değişiklik yapamaz.',
        style: context.text.bodySmall?.copyWith(color: context.scheme.onSurfaceVariant),
      ),
      if (_code case final code?) ...[
        const SizedBox(height: 28),
        Slip(
          title: widget.ledger.group.name,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: SelectableText(code, style: context.text.displaySmall?.copyWith(letterSpacing: 4)),
            ),
            const SizedBox(height: 8),
            Text('Kod 7 gün geçerli. Kodu bilen herkes katılabilir.', style: context.text.bodySmall),
          ],
        ),
      ],
    ],
  );
}
