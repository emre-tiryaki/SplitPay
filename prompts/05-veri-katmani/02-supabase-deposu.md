# 05.02 · Supabase deposu

## Bağlam
Gerçek veri PostgREST, RPC, Storage, Realtime ve `get-rate` üzerinden gelir.

## İstek
`SupabaseRepository` sınıfını yaz.

## Kısıtlar
- Okuma RLS'ten, çok tablolu yazma RPC'den geçer.
- Tek kayıt birden çok satırı değiştirdiği için Realtime olayları birleştirilir ve veri bir kez yenilenir.
- RLS yasak satırı hata vermeden eler. Güncelleme ve silme boş dönerse `not_allowed` sayılır.

## Kabul kriterleri
- Bir cihazdaki değişiklik diğer cihaza kendiliğinden ulaşıyor.
