# 02 · Veritabanı ve yetki

## Bağlam
`docs/PLAN.md` rolleri, tabloları ve iş kurallarını tanımlıyor. Backend Supabase (PostgreSQL, Auth, Storage, Edge Functions).

## Ortak kısıtlar
Bu klasördeki bütün promptlar için geçerlidir.

- Birden çok tabloya yazan işlemler (harcama, ödeme, davet, rol) tek transaction'lık RPC olur.
- `security definer` fonksiyonların `search_path` değeri boştur. İstemciye açık olanlar çağıranın rolünü kendisi kontrol eder, iç fonksiyonlar istemciye kapalıdır.
- Hata kodları (`not_allowed`, `rate_missing`, `balance_not_zero` gibi) istemcide Türkçe mesaja çevrilir.
- Yetki değişirse `test/fake_repository.dart` ve iki tarafın testleri de değişir.

## Promptlar

| No | Prompt | Çıktı |
|---|---|---|
| 02.01 | [Şema](01-sema.md) | `supabase/migrations/*_schema.sql` |
| 02.02 | [Rol fonksiyonları](02-rol-fonksiyonlari.md) | `supabase/migrations/*_functions.sql` |
| 02.03 | [RLS politikaları](03-rls-politikalari.md) | `supabase/migrations/*_policies.sql` |
| 02.04 | [Grup ve davet](04-grup-ve-davet.md) | `create_group`, `create_invite`, `accept_invite` |
| 02.05 | [Üyelik ve rol](05-uyelik-ve-rol.md) | `set_member_role`, `remove_member` |
| 02.06 | [Harcama kaydı](06-harcama-kaydi.md) | `save_expense`, `delete_expense` |
| 02.07 | [Ödeme ve onay](07-odeme-ve-onay.md) | `record_settlement`, `decide_settlement`, `net_balance` |
| 02.08 | [Bildirim ve geçmiş](08-bildirim-ve-gecmis.md) | `log_event`, `on_comment_added` |
| 02.09 | [Kur fonksiyonu](09-kur-fonksiyonu.md) | `supabase/functions/get-rate/` |
| 02.10 | [Fiş depolama](10-fis-depolama.md) | `receipts` bucket'ı |
| 02.11 | [Hesapsız kişiler](11-hesapsiz-kisiler.md) | `supabase/migrations/*_guests.sql` |
