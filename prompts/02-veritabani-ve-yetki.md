# 02 · Veritabanı ve yetki

## Bağlam
`docs/PLAN.md` rolleri, tabloları ve iş kurallarını tanımlıyor. Backend Supabase (PostgreSQL, Auth, Storage, Edge Functions).

## İstek
Migration'ları, RLS politikalarını ve kur çeken Edge Function'ı yaz.
- Birden çok tabloya yazan işlemler (harcama, ödeme, davet, rol) tek transaction'lık RPC olsun.
- Kuru yalnızca `get-rate` fonksiyonu yazabilsin. İstemciden gelen kura güvenilmesin.
- Bildirim ve geçmiş kayıtlarını trigger'lar üretsin.

## Kısıtlar
- Bütün tablolarda RLS açık, tablo yetkileri açıkça verilir, `anon` hiçbir tabloya erişemez.
- `security definer` fonksiyonların `search_path` değeri boştur ve her biri çağıranın rolünü kontrol eder.
- Hata kodları (`not_allowed`, `rate_missing`, `balance_not_zero` gibi) istemcide Türkçe mesaja çevrilir.

## Kabul kriterleri
- Testler gerçek PostgreSQL üzerinde, `authenticated` rolüyle çalışıyor.
- Üye başkasının harcamasını silemiyor, izleyici hiçbir şey yazamıyor, grup dışındaki kişi hiçbir şey göremiyor.
- 100,00 / 3 bölüşümünde kuruş kaybolmuyor, net bakiyeler toplamı sıfır.
