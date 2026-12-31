# 02.04 · Grup ve davet

## Bağlam
Grup kurmak ve gruba katılmak birden çok tabloya yazar.

## İstek
Grup kuranı sahip yapan, süreli davet kodu üreten ve kodla gruba alan RPC'leri yaz.

## Kısıtlar
- Davet kodu 8 karakterdir ve 7 gün geçerlidir.
- Davet yalnızca üye veya izleyici rolü verir.
- Kodda büyük küçük harf fark etmez. Zaten üye olan kişinin rolü değişmez.

## Kabul kriterleri
- Süresi geçmiş veya olmayan kod `invite_invalid` döndürüyor.
- Ayrılmış kişi yeni bir davetle geri dönebiliyor.
