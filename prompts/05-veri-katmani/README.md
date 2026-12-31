# 05 · Veri katmanı

## Bağlam
Uygulama Supabase ile çalışır. Anahtar girmeden denenebilmesi ve ekran testlerinin sabit veriyle koşması da gerekiyor.

## Ortak kısıtlar
Bu klasördeki bütün promptlar için geçerlidir.

- Durum yönetimi Riverpod, gezinme go_router. Başka katman eklenmez.
- Ekranlar hangi deponun çalıştığını bilmez. Tek istisna, karşılama ve profil ekranlarındaki demo seçenekleridir.

## Promptlar

| No | Prompt | Çıktı |
|---|---|---|
| 05.01 | [Repository arayüzü](01-repository-arayuzu.md) | `lib/data/repository.dart` |
| 05.02 | [Supabase deposu](02-supabase-deposu.md) | `lib/data/supabase_repository.dart` |
| 05.03 | [Demo deposu](03-demo-deposu.md) | `lib/data/demo_repository.dart` |
| 05.04 | [Açılış ve anahtarlar](04-acilis-ve-anahtarlar.md) | `lib/main.dart`, `config.example.json` |
| 05.05 | [Durum yönetimi](05-durum-yonetimi.md) | `lib/state.dart` |
| 05.06 | [Gezinme](06-gezinme.md) | `lib/app.dart` |
| 05.07 | [Hata mesajları](07-hata-mesajlari.md) | `lib/data/repository.dart`, `lib/data/supabase_repository.dart` |
