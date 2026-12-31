# 03.05 · Para ve IBAN biçimi

## Bağlam
Kullanıcı tutarı Türkçe biçimde yazar ve okur.

## İstek
Para biçimlendirme, tutar metnini kuruşa çevirme, kur biçimlendirme ve IBAN doğrulama fonksiyonlarını yaz.

## Kısıtlar
- `123450` kuruş `1.234,50 ₺` olarak görünür. Ondalık ayırıcı virgüldür.
- IBAN, `TR` ve 24 rakamdır. Kontrol basamakları da doğrulanır.

## Kabul kriterleri
- Geçersiz metin `null` döndürüyor, sıfır sayılmıyor.
- Tek rakamı yanlış yazılan IBAN reddediliyor.
