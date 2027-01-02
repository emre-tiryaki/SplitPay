# 06.04 · Grup detayı

## Bağlam
Kullanıcı önce kendi hesabını, sonra harcamaları görmek ister.

## İstek
Kullanıcının hesabını adisyon olarak, harcamaları liste olarak göster.

## Kısıtlar
- Adisyonda grubun harcaması, kullanıcının payı, cebinden çıkan ve kalan borç ya da alacak bulunur.
- Her harcama satırı kimin ödediğini ve kullanıcının payını söyler.
- İzleyici "Harcama ekle" düğmesini görmez.

## Kabul kriterleri
- Harcaması olmayan grupta kullanıcının rolüne uygun bir yönlendirme var.

## Veri
`ledgerProvider(groupId)`: grubun üyeleri, harcamaları, payları ve ödemeleri. Kalan tutar `netBalances` ile hesaplanır.

## Yetki
Grubun bütün üyeleri görür. "Harcama ekle" sahip, yönetici ve üyeye açıktır.

## Hata ve doğrulama
- Silinmiş veya erişilemeyen grupta "Bu gruba erişimin yok" yazar.

## Test senaryoları
- İzleyici yazma eylemi görmez: `test/app_test.dart`, "a viewer sees no write actions".
- Var olmayan grup hata vermeden açılır: `test/app_test.dart`, "every screen fits a small phone with large text".
