# 04 · Tasarım sistemi

## Bağlam
Masada hesap bölüşmek herkesin bildiği bir an. Tasarımın çıkış noktası lokanta masası ve adisyon.

## İstek
Tema ve ortak bileşenleri yaz.
- **Adisyon** tek imza öğedir: alt kenarı yırtık, satırları noktalı çizgiyle tutara bağlanan kâğıt fiş. Yalnızca hesabın kendisi gösterilirken kullanılır.
- Geri kalan her şey sakin: çizgiyle ayrılan düz listeler, kart yığını yok.

| Renk | Açık | Koyu | Kullanım |
|---|---|---|---|
| Petrol | `#0B4F5C` | `#7CC4CF` | Ana renk |
| Safran | `#F2B632` | `#F2B632` | Tek ana eylem |
| Masa | `#DFE9E8` | `#0E2126` | Zemin |
| Kâğıt | `#FFFFFF` | `#17313A` | Fiş ve formlar |
| Çay | `#A93A1E` | `#FF9C80` | Borç |
| Yaprak | `#276B43` | `#7FCF9F` | Alacak |

Yazı tipi Familjen Grotesk: ₺ işareti var, rakamları eşit genişlikte.

## Kısıtlar
- Borç ve alacak yalnızca renkle anlatılmaz, metinle de yazılır.
- Dokunma hedefi en az 48 dp. Sistem yazı boyutu desteklenir.
- Metinler Türkçe, cümle düzeninde, eylemi söyler ("Harcamayı kaydet").

## Kabul kriterleri
- Açık ve koyu tema aynı bileşenlerle çalışıyor.
- Boş, yükleniyor ve hata durumlarında kullanıcı ne yapacağını görüyor.
