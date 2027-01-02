# 06.10 · İstatistik ve bütçe

## Bağlam
Grup, ay sonunda paranın nereye gittiğini görmek ister.

## İstek
Ay ay gezilebilen, kategoriye ve ödeyene göre toplamları gösteren ekranı ve kategori bazlı aylık bütçe ekranını yaz.

## Kısıtlar
- Toplamlar grup para birimindedir. Gelecek aylara gidilemez.
- Bütçeyi yalnızca sahip ve yönetici düzenler. Boş bırakılan bütçe kaldırılır.
- Bütçe aşımı renkle birlikte metinle de söylenir.

## Kabul kriterleri
- Bütçesi olan kategori, o ay harcama olmasa da görünüyor.

## Veri
`Ledger` içindeki harcamalar ve `group_budgets`. Toplamlar cihazda hesaplanır. Bütçe `setBudget` ile yazılır.

## Yetki
İstatistiği herkes görür. Bütçeyi sahip ve yönetici yazar, RLS başkasını reddeder.

## Hata ve doğrulama
- Bütçe sıfırdan büyüktür. Boş alan kaydı siler.
- Harcama olmayan ayda "Bu ay harcama yok." yazar.

## Test senaryoları
- Üye bütçe koyamaz: `supabase/tests/policies_test.sql`, "member cannot set budgets".
- Bütçe gerçek sunucuya yazılır: `integration/supabase_test.dart`, "comments, receipts, budgets and events".
- Bütçe konur, değişir, kaldırılır: `test/actions_test.dart`, "set, change and clear budgets".
