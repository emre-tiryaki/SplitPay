import 'models.dart';

/// Net position per member in the group currency. Positive means the group
/// owes them. The values always sum to zero.
Map<String, int> netBalances(Ledger ledger) {
  final net = {for (final member in ledger.members) member.userId: 0};
  void add(String userId, int amount) => net[userId] = (net[userId] ?? 0) + amount;

  for (final expense in ledger.expenses) {
    add(expense.paidBy, expense.baseAmount);
    for (final share in expense.shares) {
      add(share.userId, -share.baseShare);
    }
  }
  for (final settlement in ledger.settlements) {
    if (settlement.status != SettlementStatus.confirmed) continue;
    add(settlement.from, settlement.amount);
    add(settlement.to, -settlement.amount);
  }
  return net;
}

typedef Transfer = ({String from, String to, int amount});

/// Turns net balances into at most `n - 1` payments.
///
/// Repeatedly matches the largest debtor with the largest creditor. The true
/// minimum is NP-hard, so this can occasionally need one payment more.
List<Transfer> simplify(Map<String, int> balances) {
  final open = Map.of(balances)..removeWhere((_, amount) => amount == 0);
  final transfers = <Transfer>[];
  while (open.isNotEmpty) {
    final debtor = open.entries.reduce((a, b) => b.value < a.value ? b : a);
    final creditor = open.entries.reduce((a, b) => b.value > a.value ? b : a);
    if (debtor.value >= 0 || creditor.value <= 0) {
      throw ArgumentError.value(balances, 'balances', 'must sum to zero');
    }
    final amount = -debtor.value < creditor.value ? -debtor.value : creditor.value;
    transfers.add((from: debtor.key, to: creditor.key, amount: amount));
    open[debtor.key] = debtor.value + amount;
    open[creditor.key] = creditor.value - amount;
    open.removeWhere((_, amount) => amount == 0);
  }
  return transfers;
}
