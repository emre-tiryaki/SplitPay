# 06.11 · Grup ayarları ve geçmiş

## Bağlam
Gruptan ayrılmak ve grubu silmek, yanlışlıkla yapılmaması gereken işlemlerdir.

## İstek
Grup adı ve simgesini düzenleme, ayrılma, silme ve değişiklik geçmişi ekranlarını yaz.

## Kısıtlar
- Ad ve simgeyi yalnızca sahip ve yönetici görür ve düzenler.
- Sahip grubu silebilir, diğerleri ayrılabilir. İkisi de onay ister.

## Kabul kriterleri
- Hesabı açık olan üye neden ayrılamadığını öğreniyor.
- Geçmişte kimin, neyi, ne zaman yaptığı okunuyor.

## Veri
`groups` güncellenir veya silinir. Ayrılma `remove_member` RPC'sidir. Geçmiş `activity_log` tablosundan son 200 kayıttır.

## Yetki
Ad ve simgeyi sahip ve yönetici değiştirir, grubu sahip siler, geçmişi bütün üyeler okur.

## Hata ve doğrulama
- Grup adı 1-40 karakterdir, boşsa "Gruba bir ad ver." yazar.
- `balance_not_zero` ve `settlement_pending`: ayrılmadan önce ne yapılacağı söylenir.

## Test senaryoları
- Hesabı açık kişi ayrılamaz: `supabase/tests/policies_test.sql`, "cannot leave with a balance".
- Geçmiş, ödemenin iki tarafını yazar: `test/app_test.dart`, "the answer to a payment says whose payment it was".
- Hesabı açık kişi neden ayrılamadığını görür: `test/actions_test.dart`, "leaving needs a closed account".
