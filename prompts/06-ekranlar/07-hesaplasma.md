# 06.07 · Hesaplaşma

## Bağlam
Uygulamanın var olma nedeni: kim kime ne kadar ödeyecek?

## İstek
Sadeleştirilmiş transferleri adisyon üzerinde göster. Altına üyelerin bakiyelerini ve ödeme geçmişini ekle.

## Kısıtlar
- Kullanıcının kendi transferi vurgulanır ve tek dokunuşla ödeme kaydına geçilir.
- Bekleyen ödemenin henüz düşülmediği açıkça yazılır.
- Kişiler tam adlarıyla yazılır, böylece ilk adı aynı olanlar karışmaz.

## Kabul kriterleri
- Bütün borçlar kapandığında ekran bunu söylüyor.

## Veri
`Ledger` içindeki harcama ve ödemeler. Transferler `simplify(netBalances(ledger))` sonucudur, saklanmaz.

## Yetki
Herkes görür. Ödeme kaydını izleyici dışındakiler, kendi transferi veya hesapsız kişinin ödemesi için açar.

## Hata ve doğrulama
- Bu ekran veri yazmaz. Yükleme hatasını ortak bileşen gösterir.

## Test senaryoları
- Bütün borçlar en fazla `n - 1` ödemeyle kapanır: `test/domain_test.dart`, "settles random groups in at most n - 1 payments".
- İlk adı aynı olanlar ayırt edilir: `test/app_test.dart`, "people who share a first name can be told apart when settling".
