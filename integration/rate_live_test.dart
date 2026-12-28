// Calls the real exchange rate provider, so CI does not block on it.
import 'package:flutter_test/flutter_test.dart';
import 'package:splitpay/domain/models.dart';

import 'support.dart';

void main() {
  test('a foreign expense uses the rate of its day', () async {
    final repository = await register('Derya');
    final groupId = await repository.createGroup('Gezi', 'trip', 'TRY');
    final day = DateTime(2024, 6, 3);
    final rate = await repository.rate('EUR', 'TRY', day);
    expect(rate, inInclusiveRange(30, 40));

    await repository.saveExpense(
      ExpenseDraft(
        groupId: groupId,
        title: 'Otel',
        categoryId: 'lodging',
        amount: 10000,
        currency: 'EUR',
        mode: SplitMode.equal,
        note: '',
        spentOn: day,
        paidBy: repository.currentUserId!,
        shares: [(userId: repository.currentUserId!, weight: 1, share: 10000)],
      ),
    );
    final expense = (await repository.ledgers()).single.expenses.single;
    expect(expense.rate, closeTo(rate, 1e-6));
    expect(expense.baseAmount, (10000 * rate).round());
  });
}
