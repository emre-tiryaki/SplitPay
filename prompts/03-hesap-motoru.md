# 03 · Hesap motoru

## Bağlam
Bölüşüm ve sadeleştirme uygulamanın kalbi. Flutter'a ve veritabanına bağımlı olmamalı.

## İstek
`lib/domain/` altında saf Dart ile yaz:
- `allocate(total, weights)`: en büyük kalan yöntemiyle tam sayı dağıtımı.
- `split(mode, ...)`: eşit, tutar, yüzde ve pay bazlı bölüşüm.
- `netBalances(ledger)`: onaylı ödemeler dahil net bakiyeler.
- `simplify(balances)`: borçları en fazla `n - 1` transferle kapatan plan.

## Kısıtlar
- Para `int` kuruş. `double` yalnızca kur çarpımında kullanılır ve sonuç hemen yuvarlanır.
- Eşitlik durumunda sıra girdiye göre belirlenir, sonuç deterministiktir.
- SQL tarafındaki dağıtım ile aynı sonucu verir.

## Kabul kriterleri
- Pay toplamı her girdide tutara eşit.
- Sadeleştirme net bakiyeleri değiştirmiyor.
- Rastgele üretilmiş gruplarda bu değişmezler test ediliyor.
