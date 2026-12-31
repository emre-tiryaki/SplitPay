# 02.08 · Bildirim ve geçmiş

## Bağlam
Üyeler, hesabı etkileyen değişikliği kimin yaptığını görmeli.

## İstek
Her olayı grup geçmişine, ilgili kişilere de bildirim olarak yazan bir iç fonksiyon yaz.

## Kısıtlar
- Yazma işlemini yapan RPC olayı aynı transaction içinde kaydeder. Yorumlar doğrudan tabloya eklendiği için onların olayını trigger üretir.
- İşlemi yapan kişiye bildirim gitmez. Gruptan ayrılmış kişiye bildirim gitmez.
- İstemci olay üretemez.

## Kabul kriterleri
- Bildirimleri yalnızca sahibi okuyor.
- Sahte olay yazma denemesi reddediliyor.
