# 03 · Hesap motoru

## Bağlam
Bölüşüm ve sadeleştirme uygulamanın kalbi. Flutter'a ve veritabanına bağımlı olmamalı.

## Ortak kısıtlar
Bu klasördeki bütün promptlar için geçerlidir.

- Kod `lib/domain/` altında saf Dart'tır.
- Para `int` kuruştur. `double` yalnızca kur çarpımında kullanılır ve sonuç hemen yuvarlanır.

## Promptlar

| No | Prompt | Çıktı |
|---|---|---|
| 03.01 | [Kuruş dağıtımı](01-kurus-dagitimi.md) | `lib/domain/split.dart` |
| 03.02 | [Bölüşüm modları](02-bolusum-modlari.md) | `lib/domain/split.dart` |
| 03.03 | [Net bakiye](03-net-bakiye.md) | `lib/domain/balances.dart` |
| 03.04 | [Borç sadeleştirme](04-borc-sadelestirme.md) | `lib/domain/balances.dart` |
| 03.05 | [Para ve IBAN biçimi](05-para-ve-iban.md) | `lib/domain/money.dart` |
