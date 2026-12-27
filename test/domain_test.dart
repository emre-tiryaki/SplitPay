import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:splitpay/domain/balances.dart';
import 'package:splitpay/domain/models.dart';
import 'package:splitpay/domain/money.dart';
import 'package:splitpay/domain/split.dart';

int sum(Iterable<int> values) => values.fold(0, (a, b) => a + b);

void main() {
  group('allocate', () {
    // The same vectors are checked against SQL in supabase/tests/policies_test.sql.
    test('matches the database implementation', () {
      expect(allocate(10000, [1, 1, 1]), [3334, 3333, 3333]);
      expect(allocate(100, [1, 2, 4]), [14, 29, 57]);
      expect(allocate(5, [0, 1]), [0, 5]);
      expect(allocate(100000000000, [99999999999, 1]), [99999999999, 1]);
    });

    test('never loses or invents a unit', () {
      final random = Random(7);
      for (var i = 0; i < 2000; i++) {
        final total = random.nextInt(1 << 31);
        final weights = List.generate(1 + random.nextInt(12), (_) => 1 + random.nextInt(10000));
        final shares = allocate(total, weights);
        expect(sum(shares), total);
        final weightSum = sum(weights);
        for (final (index, share) in shares.indexed) {
          expect((share - total * weights[index] / weightSum).abs(), lessThan(1.001));
        }
      }
    });

    test('rejects weights without a sum', () {
      expect(() => allocate(100, [0, 0]), throwsArgumentError);
      expect(() => allocate(100, []), throwsArgumentError);
    });
  });

  group('split', () {
    test('reports what is missing', () {
      expect(split(SplitMode.exact, 1000, [400, 500]).problem, SplitProblem.amountsDontAddUp);
      expect(split(SplitMode.exact, 1000, [400, 500]).difference, 100);
      expect(split(SplitMode.exact, 1000, [600, 500]).difference, -100);
      expect(split(SplitMode.percent, 1000, [5000, 4000]).difference, 1000);
      expect(split(SplitMode.equal, 1000, []).problem, SplitProblem.noOne);
      expect(split(SplitMode.shares, 1000, [0, 0]).problem, SplitProblem.noOne);
    });

    test('supports every mode', () {
      expect(split(SplitMode.equal, 100, [9, 1, 1]).shares, [34, 33, 33]);
      expect(split(SplitMode.exact, 100, [70, 30]).shares, [70, 30]);
      expect(split(SplitMode.percent, 999, [3333, 6667]).shares, [333, 666]);
      expect(split(SplitMode.shares, 1000, [1, 1, 2]).shares, [250, 250, 500]);
    });
  });

  group('simplify', () {
    test('settles random groups in at most n - 1 payments', () {
      final random = Random(11);
      for (var i = 0; i < 1000; i++) {
        final size = 2 + random.nextInt(10);
        final amounts = List.generate(size - 1, (_) => random.nextInt(200000) - 100000);
        final balances = {
          for (final (index, amount) in [...amounts, -sum(amounts)].indexed) 'p$index': amount,
        };
        final transfers = simplify(balances);
        expect(transfers.length, lessThan(size));
        final after = Map.of(balances);
        for (final transfer in transfers) {
          expect(transfer.amount, greaterThan(0));
          after[transfer.from] = after[transfer.from]! + transfer.amount;
          after[transfer.to] = after[transfer.to]! - transfer.amount;
        }
        expect(after.values, everyElement(0));
      }
    });

    test('collapses a chain of debts', () {
      // a owes b 100 and b owes c 100, so a can pay c directly.
      expect(simplify({'a': -100, 'b': 0, 'c': 100}), [(from: 'a', to: 'c', amount: 100)]);
    });

    test('refuses balances that do not sum to zero', () {
      expect(() => simplify({'a': 100, 'b': -50}), throwsArgumentError);
    });
  });

  group('money', () {
    test('formats Turkish style', () {
      expect(formatMoney(123450, 'TRY'), '1.234,50 ₺');
      expect(formatMoney(5, 'EUR'), '0,05 €');
      expect(formatIban('TR330006100519786457841326'), 'TR33 0006 1005 1978 6457 8413 26');
    });

    test('parses what the amount field allows', () {
      expect(parseHundredths('1234,5'), 123450);
      expect(parseHundredths('12,05'), 1205);
      expect(parseHundredths('12,'), 1200);
      for (final bad in ['', ',5', '1.234', '-5', '1,234', 'abc']) {
        expect(parseHundredths(bad), isNull, reason: bad);
      }
      for (final minor in [0, 1, 10, 99, 100, 123456]) {
        expect(parseHundredths(editableAmount(minor)), minor);
      }
    });

    test('checks IBAN digits', () {
      expect(isValidTrIban('TR330006100519786457841326'), isTrue);
      expect(isValidTrIban('TR330006100519786457841327'), isFalse);
      expect(isValidTrIban('TR${'0' * 24}'), isFalse);
      expect(isValidTrIban('DE89370400440532013000'), isFalse);
    });
  });
}
