# 05.05 · Durum yönetimi

## Bağlam
Bir harcama kaydı; grup listesini, bakiyeyi, geçmişi ve bildirimleri birlikte etkiler.

## İstek
Depodan okuyan provider'ları yaz. Hepsi ortak bir değişiklik sayacını izlesin.

## Kısıtlar
- Ekranlar yazma işleminden sonra provider'ları elle yenilemez.
- Testler depoyu ve saati değiştirebilir.

## Kabul kriterleri
- Kişi veya oturum değişince eski kişinin verisi ekranda kalmıyor.
