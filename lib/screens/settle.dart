import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/balances.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../state.dart';
import '../ui/slip.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class SettleScreen extends ConsumerWidget {
  const SettleScreen({super.key, required this.ledger});

  final Ledger ledger;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(userIdProvider).valueOrNull ?? '';
    final currency = ledger.group.currency;
    final balances = netBalances(ledger);
    final transfers = simplify(balances);
    // Nobody else can record what a person without an account paid.
    final recordable = transfers.where(
      (transfer) => transfer.from == userId || transfer.to == userId || ledger.member(transfer.from).isGuest,
    );
    final canWrite = ledger.member(userId).role.canWrite;
    final pending = ledger.settlements.where((s) => s.status == SettlementStatus.pending);
    String shortName(String id) => id == userId ? 'Sen' : ledger.member(id).name.split(' ').first;

    return Scaffold(
      appBar: AppBar(title: const Text('Kim kime ödeyecek?')),
      body: ListView(
        padding: pagePadding,
        children: [
          Slip(
            title: transfers.isEmpty ? 'Hesap kapalı' : '${transfers.length} ödemeyle kapanır',
            children: [
              if (transfers.isEmpty)
                Text('Kimsenin kimseye borcu yok.', style: context.text.bodyMedium)
              else
                for (final transfer in transfers)
                  SlipRow(
                    '${shortName(transfer.from)} → ${shortName(transfer.to)}',
                    formatMoney(transfer.amount, currency),
                    strong: transfer.from == userId || transfer.to == userId,
                  ),
            ],
          ),
          if (pending.isNotEmpty) ...[
            const SizedBox(height: 16),
            for (final settlement in pending)
              Text(
                'Onay bekliyor, henüz düşülmedi: ${shortName(settlement.from)} → ${shortName(settlement.to)}, '
                '${formatMoney(settlement.amount, currency)}',
                style: context.text.bodySmall?.copyWith(color: context.scheme.onSurfaceVariant),
              ),
          ],
          if (canWrite)
            for (final transfer in recordable) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.push(
                  Uri(
                    path: '/groups/${ledger.group.id}/pay',
                    queryParameters: {
                      'from': transfer.from,
                      'to': transfer.to,
                      'amount': '${transfer.amount}',
                    },
                  ).toString(),
                ),
                child: Text(
                  transfer.from == userId
                      ? 'Öde: ${ledger.member(transfer.to).name}'
                      : transfer.to == userId
                      ? 'Ödeme aldım: ${ledger.member(transfer.from).name}'
                      : 'Ödemeyi kaydet: ${shortName(transfer.from)} → ${shortName(transfer.to)}',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          const SectionTitle('Bakiyeler'),
          for (final member in ledger.members)
            if (member.active || balances[member.userId] != 0) ...[
              _BalanceTile(member: member, balance: balances[member.userId] ?? 0, currency: currency),
              const Divider(),
            ],
          if (ledger.settlements.isNotEmpty) ...[
            const SectionTitle('Ödeme geçmişi'),
            for (final settlement in ledger.settlements)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${shortName(settlement.from)} → ${shortName(settlement.to)}'),
                subtitle: Text('${formatFullDay(settlement.createdAt)}, ${_statusNames[settlement.status]}'),
                trailing: Text(formatMoney(settlement.amount, currency), style: context.text.titleSmall),
              ),
          ],
        ],
      ),
    );
  }

  static const _statusNames = {
    SettlementStatus.pending: 'onay bekliyor',
    SettlementStatus.confirmed: 'onaylandı',
    SettlementStatus.rejected: 'reddedildi',
  };
}

class _BalanceTile extends StatelessWidget {
  const _BalanceTile({required this.member, required this.balance, required this.currency});

  final Member member;
  final int balance;
  final String currency;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Avatar.member(member),
    title: Text(member.name),
    subtitle: Text(balanceLabel(balance)),
    trailing: Text(
      formatMoney(balance.abs(), currency),
      style: context.text.titleSmall?.copyWith(
        color: context.split.forBalance(balance, context.scheme.onSurface),
      ),
    ),
  );
}

class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({
    super.key,
    required this.ledger,
    required this.from,
    required this.to,
    required this.amount,
  });

  final Ledger ledger;
  final String from;
  final String to;
  final int amount;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  late final _amount = TextEditingController(text: editableAmount(widget.amount));
  String? _problem;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = parseHundredths(_amount.text) ?? 0;
    if (amount == 0) {
      setState(() => _problem = 'Ödenen tutarı yaz.');
      return;
    }
    final immediate =
        widget.to == ref.read(repositoryProvider).currentUserId || widget.ledger.member(widget.to).isGuest;
    await ref
        .read(repositoryProvider)
        .recordSettlement(widget.ledger.group.id, from: widget.from, to: widget.to, amount: amount);
    if (!mounted) return;
    showMessage(context, immediate ? 'Ödeme kaydedildi.' : 'Ödeme onaya gönderildi.');
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    final userId = ref.watch(userIdProvider).valueOrNull;
    final receiving = widget.to == userId;
    final from = ledger.member(widget.from);
    final to = ledger.member(widget.to);
    // Recorded for someone without an account.
    final onBehalf = !receiving && widget.from != userId;
    final immediate = receiving || to.isGuest;
    final other = receiving ? from : to;
    final methods = ref.watch(paymentMethodsProvider(widget.to));

    return FormPage(
      title: receiving ? 'Ödeme aldım' : (onBehalf ? 'Ödemeyi kaydet' : 'Öde'),
      note: _problem,
      action: ActionButton(
        immediate ? 'Ödemeyi kaydet' : (onBehalf ? 'Onaya gönder' : 'Ödedim, onaya gönder'),
        onPressed: _submit,
      ),
      children: [
        Row(
          children: [
            Avatar.member(other, radius: 26),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                onBehalf ? '${from.name} → ${to.name}' : other.name,
                style: context.text.titleLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        AmountField(
          controller: _amount,
          currency: ledger.group.currency,
          label: receiving ? 'Aldığın tutar' : (onBehalf ? 'Ödenen tutar' : 'Gönderdiğin tutar'),
          onChanged: (_) => setState(() => _problem = null),
        ),
        const SizedBox(height: 12),
        Text(
          [
            if (!receiving && !onBehalf) 'SplitPay para göndermez. Parayı kendin ilet, sonra buradan bildir.',
            if (immediate)
              'Kaydettiğinde ödeme hemen bakiyeye işlenir.'
            else
              '${to.name} onaylayınca bakiyeye işlenir.',
          ].join(' '),
          style: context.text.bodySmall?.copyWith(color: context.scheme.onSurfaceVariant),
        ),
        if (!receiving && !to.isGuest) ...[
          const SectionTitle('IBAN'),
          AsyncView(
            value: methods,
            onRetry: () => ref.invalidate(paymentMethodsProvider(widget.to)),
            builder: (methods) => methods.isEmpty
                ? Text('${other.name} henüz IBAN eklememiş.', style: context.text.bodyMedium)
                : Column(
                    children: [
                      for (final method in methods)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(method.label),
                          subtitle: Text(formatIban(method.iban)),
                          trailing: IconButton(
                            tooltip: 'IBAN’ı kopyala',
                            icon: const Icon(Icons.copy),
                            onPressed: () async {
                              await Clipboard.setData(ClipboardData(text: method.iban));
                              if (context.mounted) showMessage(context, 'IBAN kopyalandı.');
                            },
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ],
    );
  }
}
