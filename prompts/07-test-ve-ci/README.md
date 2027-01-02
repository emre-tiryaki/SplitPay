# 07 · Test ve CI

## Bağlam
Para hesabı ve yetki, gözle kontrol edilerek güvenilecek konular değil.

## Ortak kısıtlar
Bu klasördeki bütün promptlar için geçerlidir.

- Test, uygulamayı bozan bir değişiklikte gerçekten kırılır.

## Promptlar

| No | Prompt | Çıktı |
|---|---|---|
| 07.01 | [Birim testleri](01-birim-testleri.md) | `test/domain_test.dart`, `test/fake_repository_test.dart` |
| 07.02 | [Widget testleri](02-widget-testleri.md) | `test/app_test.dart`, `test/actions_test.dart` |
| 07.03 | [Veritabanı testleri](03-veritabani-testleri.md) | `supabase/tests/` |
| 07.04 | [Entegrasyon testleri](04-entegrasyon-testleri.md) | `integration/` |
| 07.05 | [CI](05-ci.md) | `.github/workflows/ci.yml` |
| 07.06 | [Ekran görüntüleri](06-ekran-goruntuleri.md) | `tool/screenshots_test.dart`, `.github/workflows/screenshots.yml` |
