# 05.04 · Açılış ve anahtarlar

## Bağlam
Uygulama IDE'den, terminalden veya CI'dan başlatılabilir. Hiçbirinde fazladan bir parametre hatırlamak gerekmemeli.

## İstek
Sunucu adresini ve anahtarını `assets/config/config.json` dosyasından oku ve Supabase'e bağlan. Derlemede `--dart-define` ile `SUPABASE_URL` ve `SUPABASE_KEY` verildiyse onları kullan. CI bu değerleri repo değişkenlerinden okusun.

## Kısıtlar
- Anahtarlar repoya girmez. Repoda yalnızca örnek ayar dosyası bulunur.
- `config.json` olmadan da derleme ve testler çalışır.
- `service_role` anahtarı uygulamaya konmaz, çünkü `config.json` uygulamanın içine paketlenir.

## Kabul kriterleri
- `config.json` doluyken düz `flutter run` uygulamayı açıyor.
- Anahtarsız derlenen uygulama örnek veri göstermiyor, neyin eksik olduğunu söylüyor.
