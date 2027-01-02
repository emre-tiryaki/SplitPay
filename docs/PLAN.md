# SplitPay planı

## Amaç

Bir grup harcamayı girer, uygulama borçları en sade hâliyle gösterir, taraflar ödemeyi karşılıklı onaylar.

## Roller

Roller grup bazındadır. Aynı kişi bir grupta sahip, başka bir grupta izleyici olabilir.

| İşlem | Sahip | Yönetici | Üye | İzleyici |
|---|:-:|:-:|:-:|:-:|
| Grubu ve hareketleri görme | ✓ | ✓ | ✓ | ✓ |
| Harcama ekleme, yorum yazma | ✓ | ✓ | ✓ | |
| Kendi harcamasını düzenleme ve silme | ✓ | ✓ | ✓ | |
| Başkasının harcamasını düzenleme ve silme | ✓ | ✓ | | |
| Ödeme kaydetme (taraf olduğu veya hesapsız kişinin yaptığı) | ✓ | ✓ | ✓ | |
| Adıyla hesapsız kişi ekleme | ✓ | ✓ | ✓ | |
| Ödemeyi onaylama | alıcı | alıcı | alıcı | |
| Davet, bütçe, grup adı, hesapsız kişinin adı | ✓ | ✓ | | |
| Üye ↔ izleyici rolü değiştirme | ✓ | ✓ | | |
| Yönetici atama, sahipliği devretme, grubu silme | ✓ | | | |

## İş kuralları

1. Tutarlar en küçük birimde (kuruş) tam sayı olarak saklanır. Kayan noktalı sayı kullanılmaz.
2. Payların toplamı her zaman harcama tutarına eşittir. Artan kuruşlar en büyük kalan yöntemiyle dağıtılır.
3. Gruptaki net bakiyelerin toplamı her zaman sıfırdır.
4. Döviz harcaması, harcama tarihindeki kurla çevrilir. Kur harcamaya yazılır, sonradan değişmez.
5. Ödemeyi borçlu kaydederse alıcının onayı beklenir. Alıcı kaydederse doğrudan onaylanır. Yalnızca onaylı ödemeler bakiyeyi değiştirir.
6. Bakiyesi sıfır olmayan veya bekleyen ödemesi olan üye gruptan ayrılamaz.
7. Grubun para birimi kurulduktan sonra değişmez.
8. Gruba hesabı olmayan kişiler adlarıyla eklenebilir. Harcama ve bölüşümde üyelerden farkları yoktur, ama rolleri yoktur ve ödeme onaylayamazlar. Onlara yapılan ödeme hemen işlenir.

## Tablolar (16)

| Tablo | Görevi |
|---|---|
| `profiles` | Kullanıcıların ve hesapsız kişilerin adı ve avatar rengi |
| `currencies` | Desteklenen para birimleri |
| `categories` | Harcama kategorileri |
| `exchange_rates` | Frankfurter'dan alınan günlük kurlar |
| `groups` | Gruplar |
| `group_members` | Üyelik ve rol |
| `group_invites` | Süreli davet kodları |
| `group_budgets` | Kategori bazlı aylık bütçe |
| `expenses` | Harcamalar |
| `expense_splits` | Kişi başına düşen paylar |
| `expense_receipts` | Fiş fotoğrafları |
| `expense_comments` | Harcama yorumları |
| `settlements` | Ödemeler ve onay durumu |
| `payment_methods` | Kullanıcının IBAN bilgileri |
| `notifications` | Kişiye özel bildirimler |
| `activity_log` | Grubun değişiklik geçmişi |

## Ekranlar (23)

Karşılama, giriş, kayıt, şifre sıfırlama, gruplar, bildirimler, profil, profili düzenle, IBAN'larım, grup kur, gruba katıl, grup detayı, hesaplaşma, ödeme kaydet, harcama ekle/düzenle, harcama detayı, harcama arama, üyeler, davet, istatistik, bütçeler, grup ayarları, grup geçmişi.

## Aşamalar

1. Plan ve promptlar
2. Veritabanı, RLS ve yetki testleri
3. Hesap motoru ve birim testleri
4. Tasarım sistemi, veri katmanı, ekranlar
5. CI, ekran görüntüleri, README

## Kapsam dışı

- Uygulama içinden para transferi
- Hesapsız kişinin kaydını sonradan açılan bir hesaba bağlama
- Tekrarlayan harcamalar ve push bildirimi
- Birden fazla kişinin ödediği tek harcama
- Çevrimdışı yazma
