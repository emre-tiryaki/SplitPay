# 05.03 · Sahte depo

## Bağlam
Uygulama yalnızca gerçek sunucuyla çalışır, demo modu yoktur. Ekran testleri ve ekran görüntüleri ise sunucusuz ve sabit veriyle koşmalı.

## İstek
Örnek veriyi bellekte tutan `FakeRepository` sınıfını `test/` altında yaz.

## Kısıtlar
- `supabase/migrations` içindeki yetki ve iş kurallarını aynen uygular.
- Örnek veri depo metotlarıyla üretilir, böylece kurallara o da uyar.
- Testler istedikleri kişi olarak davranabilir.
- Örnek IBAN'lar gerçek bir hesaba ait olamaz.

## Kabul kriterleri
- `lib/` içinde örnek veri veya demo seçeneği yok.
