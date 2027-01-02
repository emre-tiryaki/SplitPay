# Mimari

Genel çizim [README](../README.md#mimari) içinde. Burada katmanların sınırları ve bir işlemin yolu var.

## Katmanlar

| Katman | Yer | Görevi | Bilmediği |
|---|---|---|---|
| Ekranlar | `lib/screens` | Veriyi gösterir, kullanıcı eylemini iletir | Supabase |
| Ortak arayüz | `lib/ui` | Tema, adisyon, yükleme ve hata görünümleri | Ekranların işi |
| Durum | `lib/state.dart` | Veriyi okur, değişiklikte yeniler | Arayüz |
| Hesap motoru | `lib/domain` | Modeller, bölüşüm, bakiye, para biçimi | Flutter arayüzü, ağ |
| Veri | `lib/data` | `Repository` arayüzü ve Supabase karşılığı | Ekranlar |
| Backend | `supabase` | Tablolar, yetki, RPC, kur fonksiyonu | İstemciye güvenmez |

Testler `Repository` yerine `test/fake_repository.dart` kullanır. Sahte depo, veritabanındaki kuralların aynısını uygular.

## Bir harcamanın yolu

1. `ExpenseFormScreen` payları `split` ile hesaplar ve canlı gösterir.
2. Kaydedince `Repository.saveExpense` bir `ExpenseDraft` gönderir. Kur ve çevrilmiş tutar gönderilmez.
3. `save_expense` RPC'si yetkiyi, üyeliği ve pay toplamını denetler. Kuru kendi tablosundan okur.
4. Harcama, paylar, geçmiş ve bildirimler tek transaction içinde yazılır.
5. Depo `changes` akışına haber verir. Açık provider'lar veriyi yeniden okur.
6. Diğer cihazlar aynı haberi Realtime ile alır.

## Hata yönetimi

- Backend `not_allowed` gibi bir kod döndürür.
- `SupabaseRepository` her hatayı `AppException` türüne çevirir.
- `AppException.message` kullanıcıya Türkçe metni verir. Bilinmeyen hata teknik ayrıntı göstermez.
- RLS yasak satırı sessizce elediği için, boş dönen grup güncellemesi ve silmesi `not_allowed` sayılır.

## Kararlar

| Karar | Neden | Bedeli |
|---|---|---|
| Firebase yerine Supabase | Veri ilişkisel. Transaction, yabancı anahtar ve RLS hazır geliyor | SQL bilgisi gerekir |
| Çok tablolu yazma RPC ile | Yarım kayıt oluşmaz, kural tek yerde durur | Kural değişikliği migration ister |
| Bakiye saklanmaz | Kayıtlarla çelişemez | Her açılışta hesaplanır |
| Bölüşüm hem Dart'ta hem SQL'de | Kullanıcı payı kaydetmeden görür | İki taraf aynı örneklerle sınanır |
| Grup bütün verisiyle yüklenir | Bakiye, arama ve istatistik ek istek istemez | Binlerce harcamada sayfalama gerekir |

## Kod kuralları

- Kod ve yorumlar İngilizce, arayüz ve dokümanlar Türkçedir.
- Para her yerde en küçük birimde `int` olarak tutulur.
- Ekranlar yazma işleminden sonra veriyi elle yenilemez.
- Davranış değişirse ilgili prompt aynı değişiklikte güncellenir.
