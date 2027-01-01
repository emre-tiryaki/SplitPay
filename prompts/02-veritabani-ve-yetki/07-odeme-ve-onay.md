# 02.07 · Ödeme ve onay

## Bağlam
Borçlunun "ödedim" demesi alacağı tek başına kapatmamalı.

## İstek
Ödeme kaydeden ve bekleyen ödemeyi sonuçlandıran RPC'leri ve net bakiye fonksiyonunu yaz.

## Kısıtlar
- Yalnızca ödemenin iki tarafı kayıt açabilir. İzleyici kayıt açamaz. Hesapsız kişilerin istisnası 02.11'dedir.
- Borçlu kaydederse ödeme bekler, alıcı kaydederse doğrudan onaylanır.
- Yalnızca alıcı onaylar veya reddeder. Karar bir kez verilir.

## Kabul kriterleri
- Bekleyen ödeme bakiyeyi değiştirmiyor.
- Net bakiyelerin toplamı sıfır.
