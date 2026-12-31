# 05.07 · Hata mesajları

## Bağlam
Backend kod döndürür, kullanıcı ne yapacağını bilmek ister.

## İstek
Backend, oturum ve bağlantı hatalarını tek bir `AppException` türünde topla ve Türkçe mesaja çevir.

## Kısıtlar
- Mesaj mümkünse çözümü de söyler ("Yeni bir kod iste").
- Bilinmeyen hata teknik ayrıntı göstermez.

## Kabul kriterleri
- Veritabanının döndürdüğü her hata kodunun Türkçe karşılığı var.
- Bağlantı yokken kullanıcı bunun bağlantı sorunu olduğunu anlıyor.
