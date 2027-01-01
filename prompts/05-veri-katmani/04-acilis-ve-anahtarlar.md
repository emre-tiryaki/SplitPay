# 05.04 · Açılış ve anahtarlar

## Bağlam
Hangi sunucuya bağlanılacağı derleme anında belli olur.

## İstek
`SUPABASE_URL` ve `SUPABASE_KEY` değerlerini `--dart-define` ile al ve Supabase'e bağlan. CI bu değerleri repo değişkenlerinden okusun.

## Kısıtlar
- Anahtarlar repoya girmez. Repoda yalnızca örnek ayar dosyası bulunur.
- `service_role` anahtarı uygulamaya konmaz.

## Kabul kriterleri
- Anahtarsız derlenen uygulama örnek veri göstermiyor, neyin eksik olduğunu söylüyor.
