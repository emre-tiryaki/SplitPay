import 'models.dart';

/// Distributes [total] in proportion to [weights] without losing a unit.
///
/// Largest-remainder method; ties go to the earlier position. Mirrors
/// `public.allocate` in the database, which is authoritative for saved data.
List<int> allocate(int total, List<int> weights) {
  final sum = weights.fold(BigInt.zero, (acc, w) => acc + BigInt.from(w));
  if (sum <= BigInt.zero) throw ArgumentError.value(weights, 'weights', 'must have a positive sum');

  final result = <int>[];
  final remainders = <BigInt>[];
  for (final weight in weights) {
    final product = BigInt.from(total) * BigInt.from(weight);
    result.add((product ~/ sum).toInt());
    remainders.add(product % sum);
  }
  final leftOver = total - result.fold<int>(0, (acc, share) => acc + share);
  final order = List.generate(weights.length, (i) => i)
    ..sort((a, b) {
      final byRemainder = remainders[b].compareTo(remainders[a]);
      return byRemainder != 0 ? byRemainder : a.compareTo(b);
    });
  for (final index in order.take(leftOver)) {
    result[index]++;
  }
  return result;
}

enum SplitProblem { noOne, amountsDontAddUp, percentsDontAddUp }

typedef SplitResult = ({List<int> shares, SplitProblem? problem, int difference});

/// Computes each person's share of [total].
///
/// [weights] means: ignored for equal, minor units for exact, hundredths of a
/// percent for percent, and share counts for shares. When the input does not
/// add up, `difference` holds what is still missing (negative: too much).
SplitResult split(SplitMode mode, int total, List<int> weights) {
  SplitResult fail(SplitProblem problem, [int difference = 0]) =>
      (shares: const [], problem: problem, difference: difference);

  if (weights.isEmpty) return fail(SplitProblem.noOne);
  final sum = weights.fold(0, (acc, w) => acc + w);
  switch (mode) {
    case SplitMode.equal:
      return (shares: allocate(total, List.filled(weights.length, 1)), problem: null, difference: 0);
    case SplitMode.exact:
      if (sum != total) return fail(SplitProblem.amountsDontAddUp, total - sum);
      return (shares: weights, problem: null, difference: 0);
    case SplitMode.percent:
      if (sum != 10000) return fail(SplitProblem.percentsDontAddUp, 10000 - sum);
      return (shares: allocate(total, weights), problem: null, difference: 0);
    case SplitMode.shares:
      if (sum == 0) return fail(SplitProblem.noOne);
      return (shares: allocate(total, weights), problem: null, difference: 0);
  }
}
