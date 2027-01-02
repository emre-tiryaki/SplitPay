# Promptlar

SplitPay, Prompt Driven Development (PDD) ile geliştirilir: önce prompt yazılır, kod prompttan türetilir.

Her konu bir klasör, her özellik o klasörde ayrı bir prompttur. Klasörün `README.md` dosyası konunun bağlamını, ortak kısıtlarını ve prompt listesini tutar.

## Kurallar

1. Her değişiklik bu klasörde bir promptla başlar. Prompt ve ondan çıkan kod aynı PR'da yer alır.
2. Klasör adı `NN-konu`, dosya adı `NN-kisa-ad.md` biçimindedir. `06.05`, 06 numaralı klasördeki 05 numaralı prompttur. Numara verilmiş bir prompt silinmez.
3. Bir prompt tek bir özelliği anlatır. İkinci bir özellik gerekiyorsa yeni dosya açılır ve klasörün listesine eklenir.
4. Davranış değişirse ilgili prompt da güncellenir. Kod ile prompt çelişiyorsa bu bir hatadır.
5. Her prompt şu dört bölümü taşır: **Bağlam**, **İstek**, **Kısıtlar**, **Kabul kriterleri**. Ekran promptları (06) bunlara **Veri**, **Yetki**, **Hata ve doğrulama** ve **Test senaryoları** bölümlerini ekler. Yalnızca `00-istekler` bu kuralın dışındadır.
6. Prompt, klasörünün `README.md` dosyasındaki ortak kısıtlarla birlikte okunur.

Gereksinimden prompta, koda ve teste giden tablo [docs/GEREKSINIMLER.md](../docs/GEREKSINIMLER.md) içinde.

## Dizin

| No | Konu | Prompt sayısı | Çıktı |
|---|---|---|---|
| 00 | [İstekler](00-istekler/README.md) | 4 | Projenin çıkış noktası |
| 01 | [Ürün ve kapsam](01-urun-ve-kapsam/README.md) | 6 | `docs/` |
| 02 | [Veritabanı ve yetki](02-veritabani-ve-yetki/README.md) | 11 | `supabase/` |
| 03 | [Hesap motoru](03-hesap-motoru/README.md) | 5 | `lib/domain/` |
| 04 | [Tasarım sistemi](04-tasarim-sistemi/README.md) | 5 | `lib/ui/` |
| 05 | [Veri katmanı](05-veri-katmani/README.md) | 7 | `lib/data/`, `lib/state.dart`, `lib/app.dart` |
| 06 | [Ekranlar](06-ekranlar/README.md) | 15 | `lib/screens/` |
| 07 | [Test ve CI](07-test-ve-ci/README.md) | 6 | `test/`, `integration/`, `supabase/tests/`, `.github/workflows/` |
| 08 | [README ve görseller](08-readme-ve-gorseller/README.md) | 3 | `README.md`, `docs/` |
