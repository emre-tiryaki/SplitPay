# 02.11 · Hesapsız kişiler

## Bağlam
Hesabı bölüşen herkes uygulamayı kurmaz. Bir kişinin adını yazmak, onu hesaba katmaya yetmeli.

## İstek
Gruba yalnızca adıyla kişi ekleyen ve adını değiştiren RPC'leri yaz. Grup kurulurken de ad listesi alınsın.

## Kısıtlar
- Hesapsız kişi, `auth.users` kaydı olmayan bir profildir ve tek bir gruba aittir. Harcama, pay ve ödeme tabloları değişmez.
- Yazma yetkisi olan herkes ekler. Adı sahip ve yönetici değiştirir, çıkarma kuralları üyelerle aynıdır.
- Hesapsız kişi eklenirken veya adı değişirken, gruptaki başka birinin adı verilemez (`name_taken`). Büyük küçük harf fark etmez. Hesabı olan biri gruba katılırken veya kendi adını değiştirirken ad denetlenmez. Adlar çakışırsa sahip veya yönetici hesapsız kişinin adını değiştirir.
- Hesapsız kişiye rol verilemez, sahiplik devredilemez, bildirim yazılmaz.
- Hesapsız kişinin ödemesini yazma yetkisi olan herkes kaydeder. Alıcının hesabı varsa onun onayı beklenir, yoksa ödeme hemen işlenir.
- Hesabı olan birinin hesapsız kişiye ödeme yaptığını yalnızca ödeyen bildirir.

## Kabul kriterleri
- Hesapsız kişi bölüşüme girebiliyor, harcamayı ödeyen olabiliyor ve borcu kapatılabiliyor.
- Grup silinince hesapsız kişileri de siliniyor.
