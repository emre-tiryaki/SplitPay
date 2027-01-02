# 06.05 · Harcama ekle ve düzenle

## Bağlam
En sık kullanılan ekran. Eşit bölünen bir harcama saniyeler içinde girilebilmeli.

## İstek
Önce tutarı, sonra ne olduğunu soran formu yaz. Kategori, ödeyen, tarih, bölüşüm ve not da bu formda olsun.

## Kısıtlar
- Bölüşüm değiştikçe kişi başı pay canlı görünür.
- Döviz seçilirse çevrilmiş tutar ve kur gösterilir. Kur alınamazsa yeniden denenebilir.
- İzleyiciler bölüşüme baştan dahil edilmez.
- Uyarılar ilk kaydetme denemesinden önce gösterilmez.

## Kabul kriterleri
- Eksik yüzde veya tutar, miktarıyla birlikte söyleniyor.
- Hiçbir şey değiştirilmeden kaydedilen harcamanın payları aynı kalıyor.

## Veri
`save_expense` RPC'si `expenses` ve `expense_splits` tablolarına yazar. Kur `get-rate` fonksiyonundan gelir ve `exchange_rates` içinde saklanır.

## Yetki
Sahip, yönetici ve üye ekler. Düzenlemeyi kaydı giren kişi, yönetici ve sahip yapar. `can_edit_expense` bunu sunucuda denetler.

## Hata ve doğrulama
- Tutar sıfırdan büyük, başlık 1-80, not en fazla 500 karakterdir. Tarih gelecekte olamaz.
- `split_mismatch`, `rate_missing`, `not_a_member`, `member_left`, `date_in_future` Türkçe mesaja çevrilir.

## Test senaryoları
- Yüzdeler 100 etmeden kayıt yapılmaz: `test/app_test.dart`, "percentages must reach 100".
- Değiştirilmeden kaydedilen harcama aynı kalır: `test/app_test.dart`, "an edited expense keeps its values".
- Eski kur korunur: `supabase/tests/policies_test.sql`, "editing keeps the frozen rate".
