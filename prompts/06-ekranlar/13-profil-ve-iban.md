# 06.13 · Profil ve IBAN

## Bağlam
Borçlunun ödeme yapabilmesi için alıcının IBAN'ı gerekir.

## İstek
Profil, profil düzenleme ve IBAN ekranlarını yaz.

## Kısıtlar
- Hatalı IBAN kaydedilmez, neyin kontrol edileceği söylenir.
- IBAN'ı kimlerin göreceği ekranda yazar. Silmek onay ister.

## Kabul kriterleri
- Avatar rengi ve ad, kaydetmeden önce önizleniyor.

## Veri
`profiles` ve `payment_methods`. IBAN `TR` ve 24 rakam olarak saklanır.

## Yetki
Kişi yalnızca kendi profilini ve IBAN'larını değiştirir. Grup arkadaşları IBAN'ı okuyabilir.

## Hata ve doğrulama
- Ad 1-60, IBAN etiketi 1-40 karakterdir. IBAN'ın kontrol basamakları cihazda, biçimi veritabanında doğrulanır.

## Test senaryoları
- Yanlış rakamlı IBAN reddedilir: `test/domain_test.dart`, "checks IBAN digits".
- Yabancı kişi IBAN göremez: `supabase/tests/policies_test.sql`, "outsiders cannot read an IBAN".
- IBAN eklenir ve silinir: `test/actions_test.dart`, "add and delete an IBAN".
