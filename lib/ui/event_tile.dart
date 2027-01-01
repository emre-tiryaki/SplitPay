import 'package:flutter/material.dart';

import '../domain/models.dart';
import '../domain/money.dart';
import 'theme.dart';
import 'widgets.dart';

String _describe(AppEvent event) {
  final amount = event.amount == null ? '' : formatMoney(event.amount!, event.currency!);
  return switch (event.kind) {
    EventKind.groupCreated => 'grubu kurdu',
    EventKind.memberJoined =>
      event.subject.isEmpty ? 'gruba katıldı' : '${event.subject} kişisini gruba ekledi',
    EventKind.memberLeft =>
      event.subject == event.actorName ? 'gruptan ayrıldı' : '${event.subject} kişisini gruptan çıkardı',
    EventKind.roleChanged => '${event.subject} kişisinin rolünü değiştirdi',
    EventKind.expenseAdded => '“${event.subject}” harcamasını ekledi, $amount',
    EventKind.expenseUpdated => '“${event.subject}” harcamasını düzenledi, $amount',
    EventKind.expenseDeleted => '“${event.subject}” harcamasını sildi, $amount',
    EventKind.commentAdded => '“${event.subject}” harcamasına yorum yazdı',
    // Payments of people without an account carry both names.
    EventKind.settlementRequested when event.subject.isNotEmpty =>
      '$amount ödemeyi kaydetti: ${event.subject}',
    // Logged both for an approval and for a payment that counts at once.
    EventKind.settlementConfirmed when event.subject.isNotEmpty =>
      '$amount ödemeyi hesaba işledi: ${event.subject}',
    EventKind.settlementRejected when event.subject.isNotEmpty =>
      '$amount ödemeyi almadığını bildirdi: ${event.subject}',
    EventKind.settlementRequested => '$amount ödediğini bildirdi',
    EventKind.settlementConfirmed => '$amount aldığını onayladı',
    EventKind.settlementRejected => '$amount ödemeyi almadığını bildirdi',
  };
}

class EventTile extends StatelessWidget {
  const EventTile({super.key, required this.event, this.showGroup = false, this.onTap});

  final AppEvent event;
  final bool showGroup;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final when = formatMoment(event.createdAt);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: Avatar(name: event.actorName, color: event.actorColor),
      title: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '${event.actorName} ',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(text: _describe(event)),
          ],
        ),
        style: context.text.bodyMedium,
      ),
      subtitle: Text(showGroup ? '${event.groupName}, $when' : when),
      trailing: event.unread
          ? Semantics(
              label: 'Okunmadı',
              child: Icon(Icons.circle, size: 10, color: context.scheme.primary),
            )
          : null,
      onTap: onTap,
    );
  }
}
