# 07.04 · Entegrasyon testleri

## Bağlam
`SupabaseRepository` ile backend arasındaki sözleşme, ikisi ayrı test edilince görünmez.

## İstek
`SupabaseRepository` sınıfını Docker'da çalışan gerçek bir Supabase'e karşı test et.

## Kısıtlar
- İki ayrı cihaz gibi davranan iki oturum kullanılır.
- Dış kur servisine giden test ayrı dosyadadır.

## Kabul kriterleri
- Harcama, onay, fiş, bütçe, Realtime ve şifre sıfırlama sınanıyor.
