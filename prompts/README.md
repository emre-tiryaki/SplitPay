# Promptlar

SplitPay, Prompt Driven Development (PDD) ile geliştirilir: önce prompt yazılır, kod prompttan türetilir.

## Kurallar

1. Her değişiklik bu klasörde bir promptla başlar. Prompt ve ondan çıkan kod aynı PR'da yer alır.
2. Dosya adı `NN-kisa-ad.md` biçimindedir. Numara verilmiş bir prompt silinmez.
3. Davranış değişirse ilgili prompt da güncellenir. Kod ile prompt çelişiyorsa bu bir hatadır.
4. Her prompt şu dört bölümü taşır: **Bağlam**, **İstek**, **Kısıtlar**, **Kabul kriterleri**.

## Dizin

| No | Prompt | Çıktı |
|---|---|---|
| 00 | [İlk istek](00-ilk-istek.md) | Projenin çıkış noktası |
| 01 | [Ürün ve kapsam](01-urun-ve-kapsam.md) | `docs/PLAN.md` |
| 02 | [Veritabanı ve yetki](02-veritabani-ve-yetki.md) | `supabase/` |
| 03 | [Hesap motoru](03-hesap-motoru.md) | `lib/domain/` |
| 04 | [Tasarım sistemi](04-tasarim-sistemi.md) | `lib/ui/` |
| 05 | [Veri katmanı](05-veri-katmani.md) | `lib/data/` |
| 06 | [Ekranlar](06-ekranlar.md) | `lib/screens/` |
| 07 | [Test ve CI](07-test-ve-ci.md) | `test/`, `.github/workflows/` |
| 08 | [README ve görseller](08-readme-ve-gorseller.md) | `README.md`, `docs/screenshots/` |
