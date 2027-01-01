# 02.01 · Şema

## Bağlam
Plandaki 16 tablonun bütünlüğü uygulama koduna değil veritabanına dayanmalı.

## İstek
Tabloları, enum'ları, yabancı anahtarları, `check` kısıtlarını ve indeksleri yaz. Para birimlerini ve kategorileri başlangıç verisi olarak ekle.

## Kısıtlar
- Tutarlar `bigint` ve 1/100 birimdir. Yalnızca iki ondalıklı para birimleri desteklenir.
- Bir grupta tek sahip olabileceğini kısmi unique indeks garanti eder.
- Gruptan ayrılan üyenin satırı silinmez, `left_at` dolar. Böylece eski harcamalarda adı görünür.

## Kabul kriterleri
- Boş ad, sıfır tutar ve biçimi bozuk IBAN veritabanınca reddediliyor.
- Migration boş bir PostgreSQL üzerinde hatasız çalışıyor.
