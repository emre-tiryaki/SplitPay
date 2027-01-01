# 03.04 · Borç sadeleştirme

## Bağlam
A, B'ye ve B, C'ye borçluysa A doğrudan C'ye ödeyebilir.

## İstek
`simplify(balances)` fonksiyonunu yaz: her adımda en büyük borçluyu en büyük alacaklıyla eşleştir.

## Kısıtlar
- En fazla `n - 1` transfer üretir. Mutlak en az transfer NP-zor olduğu için hedeflenmez.
- Toplamı sıfır olmayan girdi reddedilir.

## Kabul kriterleri
- Sadeleştirme net bakiyeleri değiştirmiyor.
- Rastgele üretilmiş gruplarda bütün borçlar kapanıyor.
