# 02.06 · Harcama kaydı

## Bağlam
Harcama ve paylar birlikte yazılmazsa bakiyeler tutmaz.

## İstek
Harcamayı paylarıyla birlikte ekleyen veya değiştiren tek bir RPC ile silen bir RPC yaz.

## Kısıtlar
- İstemciden gelen kura güvenilmez. Kur `exchange_rates` tablosundan okunur ve harcamaya yazılır.
- Düzenlemede para birimi ve tarih aynıysa eski kur korunur.
- Payların toplamı tutara eşit değilse kayıt reddedilir. Çevrilen paylar en büyük kalan yöntemiyle dağıtılır.
- Gruptan ayrılmış birinin yer aldığı harcama değiştirilemez ve silinemez.

## Kabul kriterleri
- 100,00 / 3 bölüşümünde kuruş kaybolmuyor.
- Üye başkasının harcamasını değiştiremiyor ve silemiyor.
- Kuru olmayan döviz harcaması `rate_missing` döndürüyor.
