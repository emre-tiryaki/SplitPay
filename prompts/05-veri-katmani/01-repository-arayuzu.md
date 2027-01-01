# 05.01 · Repository arayüzü

## Bağlam
Ekranların veriye ulaştığı tek bir kapı olmalı.

## İstek
Oturum, profil, grup, üyelik, harcama, ödeme ve olay işlemlerini kapsayan tek bir `Repository` arayüzü yaz.

## Kısıtlar
- Bir grubun bütün verisi tek `Ledger` nesnesidir. Bakiyeler hesap motorundan çıkar, ayrıca saklanmaz.
- İstemci harcama taslağı gönderir. Kuru ve çevrilmiş tutarları backend belirler.

## Kabul kriterleri
- İki depo da aynı arayüzü eksiksiz uyguluyor.
