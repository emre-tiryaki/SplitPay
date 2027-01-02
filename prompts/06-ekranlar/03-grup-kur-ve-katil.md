# 06.03 · Grup kur ve katıl

## Bağlam
Gruba girmenin iki yolu var: kurmak veya davet koduyla katılmak.

## İstek
Ad, kişi adları, simge ve para birimi alan grup kurma ekranını ve 8 karakterlik kod alan katılma ekranını yaz.

## Kısıtlar
- Para biriminin sonradan değişmeyeceği seçim sırasında söylenir.
- Kişiler yalnızca adlarıyla eklenir. Yazılıp listeye eklenmemiş ad kaybolmaz.

## Kabul kriterleri
- İşlem bitince kullanıcı doğrudan grubun içine geliyor.

## Veri
`create_group` RPC'si `groups`, `group_members`, `profiles` ve `activity_log` tablolarına yazar. `accept_invite` RPC'si `group_invites` okur, `group_members` yazar.

## Yetki
Oturum açan herkes grup kurar ve sahibi olur. Davetle gelen kişi davetteki rolü alır.

## Hata ve doğrulama
- Grup adı 1-40, kişi adı 1-60 karakterdir. Boş ad ve listede olan ad reddedilir.
- `invite_invalid`: kod yanlış veya süresi dolmuş. `name_taken`: bu adla biri var.

## Test senaryoları
- Aynı ad iki kez eklenemez, yazılıp eklenmemiş ad gruba girer: `test/app_test.dart`, "split a bill with people who have no account".
- Ayrılan kişi davetle döner: `test/fake_repository_test.dart`, "an invite brings a former member back".
