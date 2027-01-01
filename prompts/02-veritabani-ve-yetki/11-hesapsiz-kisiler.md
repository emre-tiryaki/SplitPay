# 02.11 · Hesapsız kişiler

## Bağlam
Hesabı bölüşen herkes uygulamayı kurmaz. Bir kişinin adını yazmak, onu hesaba katmaya yetmeli.

## İstek
Gruba yalnızca adıyla kişi ekleyen ve adını değiştiren RPC'leri yaz. Grup kurulurken de ad listesi alınsın.

## Kısıtlar
- Hesapsız kişi, `auth.users` kaydı olmayan bir profildir ve tek bir gruba aittir. Harcama, pay ve ödeme tabloları değişmez.
- Yazma yetkisi olan herkes ekler. Adı sahip ve yönetici değiştirir, çıkarma kuralları üyelerle aynıdır.
- Hesapsız kişi eklenirken veya adı değişirken, gruptaki başka birinin adı verilemez (`name_taken`). Büyük küçük harf ve i'nin noktası fark etmez ("Işıl" ile "IŞIL" aynı addır). Hesabı olan biri gruba katılırken veya kendi adını değiştirirken ad denetlenmez. Adlar çakışırsa sahip veya yönetici hesapsız kişinin adını değiştirir.
- Gruptan çıkarılmış hesapsız birinin adı yeniden eklenirse yeni kişi açılmaz, aynı kişi geri döner. Birden çok eşleşme varsa en son çıkan döner.
- Hesapsız kişiye rol verilemez, sahiplik devredilemez, bildirim yazılmaz.
- Hesapsız kişinin ödemesini yazma yetkisi olan herkes kaydeder. Alıcının hesabı varsa onun onayı beklenir, yoksa ödeme hemen işlenir.
- Hesabı olan birinin hesapsız kişiye ödeme yaptığını yalnızca ödeyen bildirir.
- Hesapsız birinin yer aldığı ödemenin kaydı, onayı ve reddi "ödeyen → alan" adlarını taşır.

## Kabul kriterleri
- Hesapsız kişi bölüşüme girebiliyor, harcamayı ödeyen olabiliyor ve borcu kapatılabiliyor.
- Çıkarılmış hesapsız kişi yeniden eklenince eski harcamaları düzenlenebiliyor.
- Grup silinince hesapsız kişileri de siliniyor.
