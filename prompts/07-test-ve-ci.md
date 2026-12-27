# 07 · Test ve CI

## Bağlam
Para hesabı ve yetki, gözle kontrol edilerek güvenilecek konular değil.

## İstek
- Birim testleri: hesap motoru ve demo deposundaki kurallar.
- Widget testleri: ana akış, bütün ekranların dar ekranda taşmadan açılması.
- Veritabanı testleri: PostgreSQL üzerinde RLS ve RPC.
- Entegrasyon testleri: `SupabaseRepository`, Docker'da çalışan gerçek bir Supabase'e karşı.
- GitHub Actions: biçim, analiz, bütün testler, APK derlemesi.
- Ekran görüntüleri: demo verisiyle widget testinden üretilir, elle alınmaz.

## Kısıtlar
- Test, uygulamayı bozan bir değişiklikte gerçekten kırılmalı.
- Dış kur servisi erişilemezse CI kırılmaz.
- Ekran görüntüsü üretimi normal test koşusunun parçası değildir.

## Kabul kriterleri
- CI yeşil ve APK artifact olarak indirilebiliyor.
