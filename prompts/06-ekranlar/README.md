# 06 · Ekranlar

## Bağlam
Hesap motoru, tasarım sistemi ve veri katmanı hazır. Ekran listesi `docs/PLAN.md` içinde.

## Ortak kısıtlar
Bu klasördeki bütün promptlar için geçerlidir.

- Yetkisi olmayan kullanıcı eylemi görmez, yine de backend reddederse anlaşılır bir mesaj görür.
- Geri alınamayan işlemler onay ister.
- Kaydet düğmesi hata varken neyin eksik olduğunu söyler.
- 360 dp genişlikte ve 1,3 kat yazı boyutunda taşma olmaz.

## Promptlar

| No | Prompt | Çıktı |
|---|---|---|
| 06.01 | [Karşılama ve oturum](01-karsilama-ve-oturum.md) | `lib/screens/auth.dart` |
| 06.02 | [Gruplar](02-gruplar.md) | `lib/screens/home.dart` |
| 06.03 | [Grup kur ve katıl](03-grup-kur-ve-katil.md) | `lib/screens/group_start.dart` |
| 06.04 | [Grup detayı](04-grup-detayi.md) | `lib/screens/group_detail.dart` |
| 06.05 | [Harcama ekle ve düzenle](05-harcama-formu.md) | `lib/screens/expense_form.dart` |
| 06.06 | [Harcama detayı](06-harcama-detayi.md) | `lib/screens/expense_detail.dart` |
| 06.07 | [Hesaplaşma](07-hesaplasma.md) | `lib/screens/settle.dart` |
| 06.08 | [Ödeme ve onay](08-odeme-ve-onay.md) | `lib/screens/settle.dart`, `lib/screens/group_detail.dart` |
| 06.09 | [Üyeler ve davet](09-uyeler-ve-davet.md) | `lib/screens/members.dart` |
| 06.10 | [İstatistik ve bütçe](10-istatistik-ve-butce.md) | `lib/screens/stats.dart` |
| 06.11 | [Grup ayarları ve geçmiş](11-grup-ayarlari-ve-gecmis.md) | `lib/screens/group_settings.dart`, `lib/screens/history.dart` |
| 06.12 | [Bildirimler](12-bildirimler.md) | `lib/screens/home.dart`, `lib/ui/event_tile.dart` |
| 06.13 | [Profil ve IBAN](13-profil-ve-iban.md) | `lib/screens/profile.dart` |
| 06.14 | [Hesapsız kişiler](14-hesapsiz-kisiler.md) | `lib/screens/group_start.dart`, `lib/screens/expense_form.dart`, `lib/screens/members.dart`, `lib/screens/settle.dart` |
| 06.15 | [Harcama arama](15-harcama-arama.md) | `lib/screens/expense_search.dart` |
