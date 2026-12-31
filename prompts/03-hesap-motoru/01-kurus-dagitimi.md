# 03.01 · Kuruş dağıtımı

## Bağlam
100,00 ₺ üç kişiye tam bölünmez. Artan kuruş kaybolmamalı.

## İstek
`allocate(total, weights)` fonksiyonunu en büyük kalan yöntemiyle, tam sayı üzerinde yaz.

## Kısıtlar
- Eşitlik durumunda sıra girdiye göre belirlenir, sonuç deterministiktir.
- SQL tarafındaki `allocate` ile aynı sonucu verir.
- Büyük tutarlarda taşma olmaz.

## Kabul kriterleri
- 10000 kuruş üç kişiye 3334, 3333, 3333 olarak bölünüyor.
- Rastgele girdilerde pay toplamı her zaman tutara eşit.
- Dart ve SQL aynı örneklerle test ediliyor.
