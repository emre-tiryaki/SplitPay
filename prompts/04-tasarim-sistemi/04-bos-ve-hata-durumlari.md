# 04.04 · Boş, yükleniyor ve hata durumları

## Bağlam
Boş bir liste veya başarısız bir istek, kullanıcıyı yolun ortasında bırakmamalı.

## İstek
Ne olduğunu ve sırada ne yapılacağını söyleyen ortak bir durum bileşeni yaz. Asenkron verinin üç durumunu tek bileşende topla.

## Kısıtlar
- Arka plandaki yenileme başarısız olursa ekrandaki veri kaybolmaz.
- Hata durumunda "Yeniden dene" eylemi bulunur.

## Kabul kriterleri
- Boş, yükleniyor ve hata durumlarında kullanıcı ne yapacağını görüyor.
