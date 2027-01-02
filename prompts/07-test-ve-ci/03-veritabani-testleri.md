# 07.03 · Veritabanı testleri

## Bağlam
Eksik bir politika ancak gerçek veritabanı rolüyle ortaya çıkar.

## İstek
RLS politikalarını ve RPC'leri gerçek PostgreSQL üzerinde test et. Kur fonksiyonunun istek ve yanıt işlemesini ayrıca test et.

## Kısıtlar
- Testler `authenticated` ve `anon` rolleriyle çalışır.
- Betik kendi veritabanını kurar ve siler, var olana dokunmaz.

## Kabul kriterleri
- Üye başkasının harcamasını silemiyor, izleyici yazamıyor, grup dışındaki kişi grup verisi göremiyor.
- İstemciye dönen her iş kuralı hatası en az bir testte üretiliyor.
- RLS'i kapalı bir tablo eklenirse test kırılıyor.
