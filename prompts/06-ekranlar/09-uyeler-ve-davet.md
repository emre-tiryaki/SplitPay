# 06.09 · Üyeler ve davet

## Bağlam
Rollerin ne yaptığı, rol verilirken anlaşılmalı.

## İstek
Üyeleri rolleriyle listele. Rol değiştirme, sahiplik devri, gruptan çıkarma ve davet kodu oluşturmayı ekle.

## Kısıtlar
- Menüde yalnızca kullanıcının gerçekten verebileceği roller bulunur.
- Sahiplik devri ve gruptan çıkarma onay ister, sonucu açıkça yazılır.
- Davet, üye veya izleyici rolüyle oluşturulur ve paylaşılmaya hazır metin olarak kopyalanır.

## Kabul kriterleri
- İzleyici ve üye, davet ve rol işlemlerini görmüyor.

## Veri
`group_members` ve `profiles` okunur. `set_member_role`, `remove_member` ve `create_invite` RPC'leri yazar.

## Yetki
Sahip her rolü verir ve sahipliği devreder. Yönetici yalnızca üye ve izleyici arasında değiştirir. Davet sahip ve yöneticiye açıktır.

## Hata ve doğrulama
- `owner_cannot_leave`, `balance_not_zero`, `settlement_pending`: kişinin neden çıkarılamadığı söylenir.
- `not_allowed`: rol bu sırada değişmişse görünür.

## Test senaryoları
- Devirden sonra eski sahip yönetici olur: `test/fake_repository_test.dart`, "ownership can be handed over".
- Yönetici yönetici atayamaz: `supabase/tests/policies_test.sql`, "admin cannot appoint admins".
- Rol değişir, sahiplik devredilir: `test/actions_test.dart`, "change a role and hand over the group".
