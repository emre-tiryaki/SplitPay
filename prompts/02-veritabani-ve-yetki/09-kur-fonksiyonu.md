# 02.09 · Kur fonksiyonu

## Bağlam
Kur Frankfurter API'sinden gelir. İstemcinin yazdığı kur, hesabı istediği gibi değiştirebilmesi demektir.

## İstek
Para birimi çifti ve tarih alan, kuru saklayıp döndüren `get-rate` Edge Function'ını yaz.

## Kısıtlar
- Kuru yalnızca bu fonksiyon yazabilir. Yalnızca oturum açmış kullanıcı çağırabilir.
- Kayıtlı kur varsa dış servise gidilmez.
- İleri tarih, bilinmeyen para birimi ve bozuk tarih reddedilir. Cihaz saati UTC'den ileride olabileceği için bir gün pay bırakılır.
- Dış servise 8 saniye zaman aşımı uygulanır.

## Kabul kriterleri
- Sağlayıcı hata verirse veya geçersiz kur dönerse hiçbir şey saklanmıyor.
- Kurun istenen tarihi ile sağlayıcının tarihi ayrı ayrı kaydediliyor.
