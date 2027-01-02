# Kimlik doğrulama ve yetkilendirme

## Kimlik doğrulama

- Kayıt, giriş ve oturum Supabase Auth ile yapılır. Uygulama şifreyi saklamaz.
- Oturumu olmayan kişi yalnızca karşılama, giriş, kayıt ve şifre sıfırlama ekranlarını açabilir. Kontrol `lib/app.dart` içindeki `_guard` fonksiyonundadır.
- `anon` rolü hiçbir tabloyu okuyamaz ve hiçbir RPC'yi çağıramaz.
- Uygulamadaki publishable anahtar gizli değildir. Veriyi RLS korur. `service_role` anahtarı yalnızca `get-rate` fonksiyonundadır.

## Roller

Roller grup bazındadır: sahip, yönetici, üye, izleyici. İşlem matrisi [PLAN.md](PLAN.md#roller) içinde.

**Neden sistem geneli yönetici yok?** Grup verisi kişilerin borçlarını ve IBAN'larını içerir. Her grubu görebilen bir rolün bu uygulamada yapacağı bir iş yok, ama ele geçirilirse herkesin verisi açılır. Merkezi rol yönetimi `group_members.role` sütunu ve aşağıdaki fonksiyonlardır.

| Fonksiyon | Sorduğu |
|---|---|
| `my_role` | Çağıran bu grupta hangi rolde? |
| `can_write` | İzleyici dışında etkin bir üye mi? |
| `is_manager` | Sahip veya yönetici mi? |
| `can_edit_expense` | Yönetici mi, ya da yazma yetkisi süren kaydı giren kişi mi? |
| `shares_group` | Bu kişiyle ortak bir grubu var mı? |

## Tablo bazında yetki

RPC yazan hücrelerde istemci tabloya doğrudan yazamaz. Boş hücre, istemciye kapalı demektir.

| Tablo | Oku | Ekle | Güncelle | Sil |
|---|---|---|---|---|
| `profiles` | Kendisi ve grup arkadaşları | Kayıt trigger'ı, RPC (hesapsız kişi) | Kendi adı ve rengi, RPC (hesapsız kişi) | |
| `currencies`, `categories` | Oturum açan herkes | | | |
| `exchange_rates` | Oturum açan herkes | Yalnızca `get-rate` | Yalnızca `get-rate` | |
| `groups` | Üyeler | RPC | Sahip, yönetici (ad, simge) | Sahip |
| `group_members` | Üyeler | RPC | RPC | |
| `group_invites` | Sahip, yönetici | RPC | | Sahip, yönetici |
| `group_budgets` | Üyeler | Sahip, yönetici | Sahip, yönetici | Sahip, yönetici |
| `expenses` | Üyeler | RPC | RPC | RPC |
| `expense_splits` | Üyeler | RPC | | RPC |
| `expense_receipts` | Üyeler | Harcamayı düzenleyebilen | | Harcamayı düzenleyebilen |
| `expense_comments` | Üyeler | İzleyici dışındakiler | | Yazan, sahip, yönetici |
| `settlements` | Üyeler | RPC | RPC | |
| `payment_methods` | Sahibi ve grup arkadaşları | Kendisi | | Kendisi |
| `notifications` | Kendisi | RPC ve trigger | Kendisi (`read_at`) | |
| `activity_log` | Üyeler | RPC ve trigger | | |

Grup silinince ona bağlı satırlar da silinir.

## Ekran bazında yetki

| Ekran veya eylem | Sahip | Yönetici | Üye | İzleyici |
|---|:-:|:-:|:-:|:-:|
| Grup detayı, arama, hesaplaşma, istatistik, geçmiş | ✓ | ✓ | ✓ | ✓ |
| Harcama ekle, ödeme kaydet, kişi ekle, yorum yaz | ✓ | ✓ | ✓ | |
| Davet, bütçe, grup adı ve simgesi | ✓ | ✓ | | |
| Grubu sil | ✓ | | | |
| Gruptan ayrıl | | ✓ | ✓ | ✓ |

Arayüz bu eylemleri gizler, ama güvenlik buna dayanmaz. Yol elle açılsa da veritabanı işlemi reddeder. `supabase/tests/policies_test.sql` bu reddi gerçek veritabanı rolleriyle sınar.
