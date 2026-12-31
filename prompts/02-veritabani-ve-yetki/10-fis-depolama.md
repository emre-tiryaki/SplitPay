# 02.10 · Fiş depolama

## Bağlam
Fiş fotoğrafı kişisel bilgi taşıyabilir.

## İstek
Fişler için herkese kapalı bir bucket ve erişim politikaları yaz.

## Kısıtlar
- Dosya yolu `{group_id}/{expense_id}/{dosya}` biçimindedir ve ait olduğu harcamayla eşleşir.
- Yalnızca JPEG, PNG, WebP ve HEIC kabul edilir, sınır 5 MB'tır.

## Kabul kriterleri
- Grup üyeleri fişi görüyor, grup dışındaki kişi göremiyor.
- Üye başkasının harcamasına fiş yükleyemiyor.
