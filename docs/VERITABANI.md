# Veritabanı tasarımı

PostgreSQL, 16 tablo. Kaynak `supabase/migrations` klasörüdür, bu doküman onu açıklar. Tablolar arası ilişkinin çizimi [README](../README.md#veri-modeli), yetkiler [YETKILENDIRME.md](YETKILENDIRME.md) içinde.

## Ortak kurallar

- `_minor` ile biten alanlar en küçük birimde tam sayıdır (kuruş, sent).
- `→` yabancı anahtarı gösterir. **Anahtar** sütunundaki PK birincil anahtardır, iki satırda görünürse anahtar bileşiktir.
- Grup silinince üyeleri, harcamaları, ödemeleri, davetleri, bütçeleri ve olayları da silinir.
- Bakiye saklanmaz, harcamalardan ve onaylı ödemelerden hesaplanır.

## `profiles`

Kullanıcılar ve hesapsız kişiler.

| Alan | Tür | Anahtar | Boş olabilir | Açıklama |
|---|---|:-:|:-:|---|
| `id` | uuid | PK |  | Kullanıcının `auth.users` kimliği, hesapsız kişide rastgele |
| `full_name` | text |  |  | 1-60 karakter |
| `color` | smallint |  |  | Avatar rengi, 0-7 |
| `created_at` | timestamptz |  |  |  |
| `guest_of` | uuid |  | ✓ | Hesapsız kişinin grubu → `groups`. Hesabı olanda boş |

## `currencies`

Desteklenen para birimleri. Hepsi iki ondalıklıdır.

| Alan | Tür | Anahtar | Boş olabilir | Açıklama |
|---|---|:-:|:-:|---|
| `code` | char(3) | PK |  | Örneğin `TRY` |
| `symbol` | text |  |  |  |
| `name` | text |  |  |  |

## `categories`

Harcama kategorileri.

| Alan | Tür | Anahtar | Boş olabilir | Açıklama |
|---|---|:-:|:-:|---|
| `id` | text | PK |  | Örneğin `food` |
| `name` | text |  |  |  |
| `position` | smallint |  |  | Sıra |

## `exchange_rates`

Günlük kurlar. Bir çift ve gün için tek kur vardır.

| Alan | Tür | Anahtar | Boş olabilir | Açıklama |
|---|---|:-:|:-:|---|
| `base` | char(3) | PK |  | → `currencies` |
| `quote` | char(3) | PK |  | → `currencies`, `base` ile aynı olamaz |
| `rate_date` | date | PK |  | İstenen gün |
| `rate` | numeric(18, 8) |  |  | Sıfırdan büyük |
| `source_date` | date |  |  | Sağlayıcının verdiği gün |
| `fetched_at` | timestamptz |  |  |  |

## `groups`

Gruplar.

| Alan | Tür | Anahtar | Boş olabilir | Açıklama |
|---|---|:-:|:-:|---|
| `id` | uuid | PK |  |  |
| `name` | text |  |  | 1-40 karakter |
| `icon` | text |  |  |  |
| `currency` | char(3) |  |  | → `currencies`, sonradan değişmez |
| `created_by` | uuid |  |  | → `profiles` |
| `created_at` | timestamptz |  |  |  |

## `group_members`

Üyelik ve rol. Grupta en fazla bir sahip olabilir.

| Alan | Tür | Anahtar | Boş olabilir | Açıklama |
|---|---|:-:|:-:|---|
| `group_id` | uuid | PK |  | → `groups` |
| `user_id` | uuid | PK |  | → `profiles` |
| `role` | group_role |  |  | owner, admin, member, viewer |
| `joined_at` | timestamptz |  |  |  |
| `left_at` | timestamptz |  | ✓ | Ayrılınca dolar, satır silinmez |

## `group_invites`

Süreli davet kodları.

| Alan | Tür | Anahtar | Boş olabilir | Açıklama |
|---|---|:-:|:-:|---|
| `code` | text | PK |  | 8 karakter |
| `group_id` | uuid |  |  | → `groups` |
| `role` | group_role |  |  | Yalnızca member veya viewer |
| `created_by` | uuid |  |  | → `profiles` |
| `expires_at` | timestamptz |  |  | 7 gün sonrası |
| `created_at` | timestamptz |  |  |  |

## `group_budgets`

Kategori bazlı aylık bütçe.

| Alan | Tür | Anahtar | Boş olabilir | Açıklama |
|---|---|:-:|:-:|---|
| `group_id` | uuid | PK |  | → `groups` |
| `category_id` | text | PK |  | → `categories` |
| `amount_minor` | bigint |  |  | Sıfırdan büyük, grup para biriminde |

## `expenses`

Harcamalar.

| Alan | Tür | Anahtar | Boş olabilir | Açıklama |
|---|---|:-:|:-:|---|
| `id` | uuid | PK |  |  |
| `group_id` | uuid |  |  | → `groups` |
| `title` | text |  |  | 1-80 karakter |
| `category_id` | text |  |  | → `categories` |
| `amount_minor` | bigint |  |  | Sıfırdan büyük, harcamanın para biriminde |
| `currency` | char(3) |  |  | → `currencies` |
| `rate` | numeric(18, 8) |  |  | Kayıt anında sabitlenen kur |
| `base_amount_minor` | bigint |  |  | Grup para birimindeki tutar |
| `split_mode` | split_mode |  |  | equal, exact, percent, shares |
| `note` | text |  |  | En fazla 500 karakter |
| `spent_on` | date |  |  | Harcama günü |
| `paid_by` | uuid |  |  | → `group_members`, aynı grupta olmalı |
| `created_by` | uuid |  |  | → `profiles` |
| `created_at` | timestamptz |  |  |  |
| `updated_at` | timestamptz |  |  |  |

## `expense_splits`

Kişi başına düşen paylar.

| Alan | Tür | Anahtar | Boş olabilir | Açıklama |
|---|---|:-:|:-:|---|
| `expense_id` | uuid | PK |  | → `expenses` |
| `user_id` | uuid | PK |  | → `profiles` |
| `weight` | bigint |  |  | Kullanıcının girdiği değer, anlamı bölüşüm moduna bağlı |
| `share_minor` | bigint |  |  | Harcamanın para biriminde |
| `base_share_minor` | bigint |  |  | Grup para biriminde |

## `expense_receipts`

Fiş fotoğrafları. Dosyalar `receipts` bucket'ındadır.

| Alan | Tür | Anahtar | Boş olabilir | Açıklama |
|---|---|:-:|:-:|---|
| `id` | uuid | PK |  |  |
| `expense_id` | uuid |  |  | → `expenses` |
| `path` | text |  |  | `{group_id}/{expense_id}/{dosya}`, tekil |
| `created_at` | timestamptz |  |  |  |

## `expense_comments`

Harcama yorumları.

| Alan | Tür | Anahtar | Boş olabilir | Açıklama |
|---|---|:-:|:-:|---|
| `id` | uuid | PK |  |  |
| `expense_id` | uuid |  |  | → `expenses` |
| `user_id` | uuid |  |  | → `profiles` |
| `body` | text |  |  | 1-500 karakter |
| `created_at` | timestamptz |  |  |  |

## `settlements`

Ödemeler ve onay durumu.

| Alan | Tür | Anahtar | Boş olabilir | Açıklama |
|---|---|:-:|:-:|---|
| `id` | uuid | PK |  |  |
| `group_id` | uuid |  |  | → `groups` |
| `from_user` | uuid |  |  | Ödeyen → `group_members` |
| `to_user` | uuid |  |  | Alan → `group_members`, ödeyenle aynı olamaz |
| `amount_minor` | bigint |  |  | Sıfırdan büyük, grup para biriminde |
| `status` | settlement_status |  |  | pending, confirmed, rejected |
| `created_by` | uuid |  |  | → `profiles` |
| `created_at` | timestamptz |  |  |  |
| `decided_at` | timestamptz |  | ✓ | Karar zamanı |

## `payment_methods`

Kullanıcının IBAN bilgileri.

| Alan | Tür | Anahtar | Boş olabilir | Açıklama |
|---|---|:-:|:-:|---|
| `id` | uuid | PK |  |  |
| `user_id` | uuid |  |  | → `profiles` |
| `label` | text |  |  | 1-40 karakter |
| `iban` | text |  |  | `TR` ve 24 rakam |
| `created_at` | timestamptz |  |  |  |

## `notifications`

Kişiye özel bildirimler.

| Alan | Tür | Anahtar | Boş olabilir | Açıklama |
|---|---|:-:|:-:|---|
| `id` | uuid | PK |  |  |
| `user_id` | uuid |  |  | Alıcı → `profiles` |
| `group_id` | uuid |  |  | → `groups` |
| `actor_id` | uuid |  |  | İşlemi yapan → `profiles` |
| `kind` | event_kind |  |  | Olay türü |
| `subject` | text |  |  | Örneğin harcamanın adı |
| `amount_minor` | bigint |  | ✓ |  |
| `currency` | char(3) |  | ✓ |  |
| `read_at` | timestamptz |  | ✓ | Okununca dolar |
| `created_at` | timestamptz |  |  |  |

## `activity_log`

Grubun değişiklik geçmişi.

| Alan | Tür | Anahtar | Boş olabilir | Açıklama |
|---|---|:-:|:-:|---|
| `id` | uuid | PK |  |  |
| `group_id` | uuid |  |  | → `groups` |
| `actor_id` | uuid |  |  | → `profiles` |
| `kind` | event_kind |  |  | Olay türü |
| `subject` | text |  |  |  |
| `amount_minor` | bigint |  | ✓ |  |
| `currency` | char(3) |  | ✓ |  |
| `created_at` | timestamptz |  |  |  |

## RPC'ler

İstemcinin çağırdığı yazma işlemleri. Hepsi yetkiyi kendisi denetler.

| RPC | Yaptığı | Döndürebildiği hatalar |
|---|---|---|
| `create_group` | Grubu, sahibini ve hesapsız kişileri yazar | `not_allowed`, `name_taken` |
| `create_invite` | 7 günlük davet kodu üretir | `not_allowed` |
| `accept_invite` | Kodla gruba alır | `not_allowed`, `invite_invalid` |
| `add_guest` | Adıyla kişi ekler | `not_allowed`, `name_taken` |
| `rename_guest` | Hesapsız kişinin adını değiştirir | `not_allowed`, `name_taken` |
| `set_member_role` | Rol değiştirir, sahipliği devreder | `not_allowed` |
| `remove_member` | Üyeyi çıkarır veya ayrılmayı işler | `not_allowed`, `owner_cannot_leave`, `balance_not_zero`, `settlement_pending` |
| `save_expense` | Harcamayı paylarıyla ekler veya değiştirir | `not_allowed`, `date_in_future`, `split_mismatch`, `not_a_member`, `member_left`, `rate_missing` |
| `delete_expense` | Harcamayı siler | `not_allowed`, `member_left` |
| `record_settlement` | Ödeme kaydeder | `not_allowed`, `not_a_member` |
| `decide_settlement` | Ödemeyi onaylar veya reddeder | `not_allowed`, `already_decided` |
