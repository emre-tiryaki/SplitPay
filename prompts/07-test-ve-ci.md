# 07 · Test ve CI

## Bağlam
Para hesabı ve yetki, gözle kontrol edilerek güvenilecek konular değil.

## İstek
- Birim testleri: hesap motoru ve demo deposundaki kurallar.
- Widget testleri: ana akış, bütün ekranların dar ekranda taşmadan açılması.
- Veritabanı testleri: PostgreSQL üzerinde RLS ve RPC.
- GitHub Actions: biçim, analiz, testler, veritabanı testleri, APK derlemesi.
- Ekran görüntüleri: demo verisiyle widget testinden üretilir, elle alınmaz.

## Kısıtlar
- Test, uygulamayı bozan bir değişiklikte gerçekten kırılmalı.
- Ekran görüntüsü üretimi normal test koşusunun parçası değildir.

## Kabul kriterleri
- CI yeşil ve APK artifact olarak indirilebiliyor.
