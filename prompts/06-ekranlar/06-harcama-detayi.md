# 06.06 · Harcama detayı

## Bağlam
"Bu neydi?" sorusunun cevabı tek ekranda olmalı.

## İstek
Payları adisyon üzerinde göster. Kur bilgisini, notu, fişleri ve yorumları altına ekle.

## Kısıtlar
- Düzenleme, silme ve fiş ekleme yalnızca yetkisi olana görünür. İzleyici yorum yazamaz.
- Fiş, kameradan veya galeriden eklenir ve yüklenmeden önce küçültülür.
- Silme onayı, fiş ve yorumların da silineceğini söyler.

## Kabul kriterleri
- Başkası tarafından silinmiş harcama açılırsa ekran bunu söylüyor.

## Veri
`Ledger` içindeki harcama ve paylar, `expense_receipts`, `expense_comments` ve `receipts` bucket'ı. Silme `delete_expense` RPC'siyle yapılır.

## Yetki
Herkes görür. Yorumu izleyici dışındakiler yazar. Düzenleme, silme ve fiş ekleme `can_edit_expense` koşuluna bağlıdır.

## Hata ve doğrulama
- Yorum 1-500 karakterdir. Fiş en fazla 5 MB olabilir.
- Kamera veya galeri izni yoksa hangi iznin açılacağı söylenir.
- `member_left`: ayrılmış birinin harcaması silinemez.

## Test senaryoları
- Yorum ve fiş gerçek sunucuda kaydedilir: `integration/supabase_test.dart`, "comments, receipts, budgets and events".
- İzleyici yorum yazamaz: `supabase/tests/policies_test.sql`, "viewer cannot comment".
- Silme onay ister: `test/actions_test.dart`, "delete only after confirming".
