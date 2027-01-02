# 06.15 · Harcama arama

## Bağlam
Uzun süren gruplarda eski bir harcamayı listede kaydırarak bulmak zor.

## İstek
Grubun harcamalarını metin, kategori ve ödeyene göre süzen arama ekranını yaz. Grup detayındaki "Harcamalar" başlığından açılsın.

## Kısıtlar
- Metin, başlıkta ve notta aranır. Büyük küçük harf ve `İ`, `I`, `ı` farkı önemsizdir.
- Filtreler birlikte uygulanır ve yazdıkça sonuç değişir.
- Arama cihazdaki grup verisinde yapılır, sunucuya yeni istek gitmez.

## Kabul kriterleri
- Sonuç yoksa ekran bunu söylüyor ve filtreleri tek dokunuşla temizletiyor.

## Veri
`Ledger` içindeki `expenses` ve `group_members`. Yeni tablo veya istek yoktur.

## Yetki
Grubun bütün üyeleri arar. RLS yüzünden başka grubun harcaması cihaza hiç gelmez.

## Hata ve doğrulama
- Boş arama bütün harcamaları gösterir. Yükleme hatasını ortak bileşen gösterir.

## Test senaryoları
- Metin, ödeyen ve kategori birlikte süzer, temizleme hepsini geri getirir: `test/app_test.dart`, "expenses are found by text, category and payer".
