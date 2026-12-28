# 05 · Veri katmanı

## Bağlam
Uygulama Supabase ile çalışır. Anahtar girmeden denenebilmesi ve ekran testlerinin sabit veriyle koşması da gerekiyor.

## İstek
Tek bir `Repository` arayüzü ve iki uygulaması:
- `SupabaseRepository`: PostgREST, RPC, Storage, Realtime ve `get-rate`.
- `DemoRepository`: bellekte örnek veri. Aynı yetki ve iş kurallarını uygular. Profil ekranından başka bir kişiye geçilebilir, böylece roller ve ödeme onayı tek cihazda denenir.

`SUPABASE_URL` ve `SUPABASE_KEY` `--dart-define` ile verilmişse Supabase, verilmemişse demo açılır.

## Kısıtlar
- Bir grubun bütün verisi tek `Ledger` nesnesidir. Bakiyeler hesap motorundan çıkar, ayrıca saklanmaz.
- Anahtarlar repoya girmez.
- Durum yönetimi Riverpod, gezinme go_router. Başka katman eklenmez.

## Kabul kriterleri
- Uygulama anahtarsız açılıyor ve demo modunda olduğunu söylüyor.
- Ekranlar hangi uygulamanın çalıştığını bilmiyor.
