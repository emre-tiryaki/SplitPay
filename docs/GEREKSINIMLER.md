# Gereksinimler ve izlenebilirlik

Her gereksinimin hangi prompttan çıktığını, hangi kodda durduğunu ve neyle sınandığını gösterir. Amaç, iş kuralları ve kapsam dışı kalanlar [PLAN.md](PLAN.md) içinde.

Test sütunundaki kısaltmalar: **W** `test/app_test.dart`, **A** `test/actions_test.dart`, **D** `test/domain_test.dart`, **F** `test/fake_repository_test.dart`, **S** `supabase/tests/policies_test.sql`, **I** `integration/supabase_test.dart`.

## Fonksiyonel gereksinimler

| No | Gereksinim | Prompt | Kod | Test |
|---|---|---|---|---|
| G01 | Kullanıcı kayıt olur, giriş ve çıkış yapar, şifresini sıfırlar | 06.01, 05.06 | `lib/screens/auth.dart` | W, A, I, `test/state_test.dart` |
| G02 | Kullanıcı grup kurar ve kurduğu grubun sahibi olur | 02.04, 06.03 | `create_group`, `lib/screens/group_start.dart` | W, S, I |
| G03 | Kullanıcı süreli davet koduyla gruba katılır | 02.04, 06.03, 06.09 | `create_invite`, `accept_invite` | A, F, S, I |
| G04 | Hesabı olmayan kişi adıyla eklenir | 02.11, 06.14 | `add_guest`, `rename_guest` | W, A, F, S, I |
| G05 | Yetkili kişi rol değiştirir, sahipliği devreder, üye çıkarır | 02.05, 06.09 | `set_member_role`, `remove_member`, `lib/screens/members.dart` | A, F, S |
| G06 | Harcama eşit, tutarla, yüzdeyle veya payla bölünür | 03.01, 03.02, 06.05 | `lib/domain/split.dart`, `save_expense` | W, D, S |
| G07 | Döviz harcaması kendi gününün kuruyla çevrilir | 02.06, 02.09 | `supabase/functions/get-rate/` | F, S, `supabase/tests/rate_test.ts` |
| G08 | Harcama görüntülenir, düzenlenir, silinir | 02.06, 06.06 | `lib/screens/expense_detail.dart`, `delete_expense` | W, A, F, S |
| G09 | Harcamaya fiş ve yorum eklenir | 02.10, 06.06 | `expense_receipts`, `expense_comments` | A, S, I |
| G10 | Harcamalar metin, kategori ve ödeyene göre aranır | 06.15 | `lib/screens/expense_search.dart` | W |
| G11 | Borçlar en fazla `n - 1` ödemeye sadeleşir | 03.03, 03.04, 06.07 | `lib/domain/balances.dart` | D, F |
| G12 | Ödeme kaydedilir, alıcı onaylar veya reddeder | 02.07, 06.08 | `record_settlement`, `decide_settlement` | W, F, S, I |
| G13 | Aylık istatistik ve kategori bütçesi görülür | 06.10 | `lib/screens/stats.dart` | W, A, S, I |
| G14 | Olaylar bildirim ve grup geçmişi olarak yazılır | 02.08, 06.11, 06.12 | `log_event`, `lib/ui/event_tile.dart` | W, F, S |
| G15 | Kullanıcı profilini ve IBAN'larını yönetir | 03.05, 06.13 | `lib/screens/profile.dart` | A, D, S, I |
| G16 | Yetkili kişi grubu düzenler veya siler | 06.11 | `lib/screens/group_settings.dart` | A, S |

## Teknik gereksinimler

| No | Gereksinim | Prompt | Test |
|---|---|---|---|
| T01 | Yetki veritabanında uygulanır, arayüz yalnızca gizler | 02.03 | S |
| T02 | Tutarlar tam sayıdır, kuruş kaybolmaz | 03.01 | D, S |
| T03 | Bir cihazdaki değişiklik diğerine kendiliğinden ulaşır | 05.02, 05.05 | I |
| T04 | Ekranlar 360 dp genişlikte ve 1,3 kat yazıda taşmaz | 04.05, 07.02 | W |
| T05 | Yükleme, hata ve boş durumlar ortak bileşenlerle gösterilir | 04.04 | W (boş durumlar) |
| T06 | Ayar dosyası doluysa uygulama ek parametresiz açılır | 05.04 | Emülatörde elle denendi |
| T07 | Her değişiklikte CI testleri koşar ve APK derler | 07.05 | `.github/workflows/ci.yml` |
