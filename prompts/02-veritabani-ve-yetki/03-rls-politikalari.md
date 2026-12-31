# 02.03 · RLS politikaları

## Bağlam
İstemci veritabanına doğrudan bağlanıyor. Tek güvenilir sınır veritabanının kendisi.

## İstek
Önce bütün yetkileri geri al, sonra uygulamanın kullandıklarını tek tek ver ve tablo politikalarını yaz.

## Kısıtlar
- Bütün tablolarda RLS açık. `anon` hiçbir tabloya erişemez.
- Harcama, pay ve ödeme tablolarına istemci doğrudan yazamaz.
- Kullanıcı yalnızca izin verilen sütunları güncelleyebilir: profilde ad ve renk, grupta ad ve simge, bildirimde `read_at`.
- Davet kodlarını yalnızca sahip ve yönetici okur. IBAN'ı sahibi ve grup arkadaşları görür.

## Kabul kriterleri
- Grup dışındaki kişi hiçbir grup verisi göremiyor.
- İzleyici hiçbir grup verisini değiştiremiyor.
- Grubun para birimi değiştirilemiyor.
