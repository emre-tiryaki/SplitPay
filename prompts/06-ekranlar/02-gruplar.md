# 06.02 · Gruplar

## Bağlam
Açılış ekranı tek soruya cevap verir: toplamda ne durumdayım?

## İstek
Toplam bakiyeyi, onay bekleyen ödemeleri ve grup listesini göster. Grup kurma ve kodla katılma buradan başlasın.

## Kısıtlar
- Farklı para birimlerindeki bakiyeler toplanmaz, ayrı ayrı gösterilir.
- Onay bekleyen ödeme listenin üstünde durur ve gruba götürür.

## Kabul kriterleri
- Grubu olmayan kullanıcı grup kurma ve katılma seçeneklerini görüyor.

## Veri
`ledgersProvider`: `groups`, `group_members`, `expenses`, `expense_splits`, `settlements`. Bakiye `netBalances` ile hesaplanır.

## Yetki
Kullanıcı yalnızca üyesi olduğu grupları görür, RLS diğerlerini eler.

## Hata ve doğrulama
- Yükleme hatasında "Yeniden dene" çıkar. Arka plandaki yenileme hatası ekrandaki veriyi silmez.

## Test senaryoları
- Çıkış yapan kişinin grupları sonraki kişiye görünmez: `test/state_test.dart`.
- Grup dışındaki kişi hiçbir şey görmez: `supabase/tests/policies_test.sql`, "outsider sees nothing".
