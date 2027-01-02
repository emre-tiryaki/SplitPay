<p align="center"><img src="docs/icon.png" width="96" alt=""></p>
<h1 align="center">SplitPay</h1>
<p align="center">Ortak harcamaları yaz, kimin kime ne kadar ödeyeceğini gör.</p>
<p align="center">
  <a href="https://github.com/emre-tiryaki/SplitPay/actions/workflows/ci.yml"><img src="https://github.com/emre-tiryaki/SplitPay/actions/workflows/ci.yml/badge.svg" alt="CI durumu"></a>
</p>

Ev arkadaşları, gezi ekipleri ve arkadaş grupları için Flutter ile yazılmış bir mobil uygulama. Backend tarafında Supabase, döviz kurlarında [Frankfurter](https://frankfurter.dev) kullanır.

| Karşılama | Gruplar | Grup | Hesaplaşma |
|:-:|:-:|:-:|:-:|
| <img src="docs/screenshots/welcome.png" width="200" alt="Karşılama ekranı"> | <img src="docs/screenshots/groups.png" width="200" alt="Grup listesi ve toplam bakiye"> | <img src="docs/screenshots/group.png" width="200" alt="Grup detayı ve onay bekleyen ödeme"> | <img src="docs/screenshots/settle.png" width="200" alt="Kim kime ödeyecek"> |

| Harcama ekle | Harcama | Ödeme | İstatistik |
|:-:|:-:|:-:|:-:|
| <img src="docs/screenshots/new-expense.png" width="200" alt="Euro ile harcama ekleme"> | <img src="docs/screenshots/expense.png" width="200" alt="Harcama detayı, paylar ve yorumlar"> | <img src="docs/screenshots/payment.png" width="200" alt="Ödeme bildirimi ve IBAN"> | <img src="docs/screenshots/stats.png" width="200" alt="Aylık istatistik ve bütçeler"> |

| Üyeler ve roller | Bildirimler | Koyu tema | Koyu tema |
|:-:|:-:|:-:|:-:|
| <img src="docs/screenshots/members.png" width="200" alt="Üyeler ve rolleri"> | <img src="docs/screenshots/notifications.png" width="200" alt="Bildirimler"> | <img src="docs/screenshots/groups-dark.png" width="200" alt="Koyu temada gruplar"> | <img src="docs/screenshots/settle-dark.png" width="200" alt="Koyu temada hesaplaşma"> |

Görseller uygulamanın kendisinden, testlerin örnek verisiyle üretilir.

## Neler yapar?

- **Hesap şart değil:** Arkadaşlarının adını yaz, hesabı böl. Yalnızca kaydı tutan kişinin hesabı olması yeter.
- **Bölüşüm:** Eşit, tutarla, yüzdeyle veya payla böler. 100 ₺ üç kişiye bölününce kuruş kaybolmaz.
- **Sadeleştirme:** Gruptaki bütün borçları, `n` kişi için en fazla `n - 1` ödemeyle kapatır.
- **Döviz:** Harcamayı kendi gününün kuruyla çevirir ve kuru sabitler. Kur sonradan değişse de hesap değişmez.
- **Onaylı ödeme:** Borçlu ödediğini bildirir, alacaklı onaylayınca bakiye değişir.
- **Roller:** Sahip, yönetici, üye ve izleyici. Kurallar veritabanında uygulanır.
- **Diğerleri:** Fiş fotoğrafı, yorum, aylık bütçe, IBAN paylaşımı, grup geçmişi, anlık güncelleme, koyu tema.

SplitPay para transferi yapmaz, yalnızca kaydını tutar.

## Çalıştır

Flutter 3.50 veya üstü gerekir.

```sh
git clone https://github.com/emre-tiryaki/SplitPay.git
cd SplitPay
flutter pub get
```

Uygulama bir Supabase projesine bağlanır:

1. [supabase.com](https://supabase.com) üzerinde bir proje aç ve [Supabase CLI](https://supabase.com/docs/guides/cli)'ı kur.
2. Veritabanını, e-posta ayarlarını ve kur fonksiyonunu gönder. Ücretsiz planda kendi SMTP sunucun yoksa önce `supabase/config.toml` içindeki `[auth.email.template.recovery]` bölümünü geçici olarak çıkar, yoksa `config push` reddedilir:

   ```sh
   supabase login
   supabase link --project-ref PROJECT_REF
   supabase db push --remote
   supabase config push
   supabase functions deploy get-rate
   ```

3. `assets/config/config.example.json` dosyasını aynı klasöre `config.json` adıyla kopyala. Proje adresini ve publishable anahtarı yaz. `config.json` git'e girmez ama uygulamanın içine paketlenir.
4. Uygulamayı başlat:

   ```sh
   flutter run
   ```

`supabase config push` e-posta doğrulamasını kapatır, böylece kayıt olan kişi hemen girer.

Şifre sıfırlama için kendi SMTP sunucun gerekir. Supabase'in hazır e-posta servisi yalnızca proje ekibine gönderir, ücretsiz planda şablon değişikliğini de kabul etmez. SMTP'yi Supabase panelinden tanımlayınca çıkardığın bölümü geri koyup `supabase config push` komutunu yeniden çalıştır.

Gmail kullanacaksan panelde **Authentication → Emails → SMTP Settings** altına sunucu `smtp.gmail.com`, port `465`, kullanıcı adı ve gönderen olarak Gmail adresini, şifre olarak 16 haneli uygulama şifresini boşluksuz yaz. Uygulama şifresini repoya veya `config.json` dosyasına koyma.

`service_role` anahtarını uygulamaya koyma. Onu yalnızca `get-rate` fonksiyonu kullanır ve Supabase kendisi sağlar.

## Mimari

```mermaid
flowchart LR
  UI["Ekranlar<br/>lib/screens"] --> State["Riverpod<br/>lib/state.dart"]
  UI --> Domain["Hesap motoru<br/>lib/domain"]
  State --> Supa["SupabaseRepository<br/>lib/data"]
  Supa -->|"okuma, RLS"| DB[("PostgreSQL")]
  Supa -->|"yazma, RPC"| DB
  Supa -->|"kur iste"| Fn["get-rate<br/>Edge Function"]
  Fn --> Fx["Frankfurter API"]
  Fn -->|"kuru sakla"| DB
  DB -->|"Realtime"| Supa
```

- **Para `int` kuruştur.** Bölüşüm en büyük kalan yöntemiyle yapılır. Aynı algoritma Dart'ta önizleme, SQL'de kayıt için çalışır ve iki taraf aynı örneklerle test edilir.
- **İstemciye güvenilmez.** Harcama, ödeme, davet ve rol değişiklikleri tek transaction'lık RPC'lerden geçer. Kuru istemci gönderemez, veritabanı kendi kayıtlı kurunu kullanır.
- **Bakiye saklanmaz.** Harcama ve onaylı ödemelerden hesaplanır, bu yüzden kayıtlarla çelişemez.

### Veri modeli

```mermaid
erDiagram
  profiles ||--o{ group_members : ""
  profiles ||--o{ payment_methods : ""
  profiles ||--o{ notifications : ""
  groups ||--|{ group_members : ""
  groups ||--o{ group_invites : ""
  groups ||--o{ group_budgets : ""
  groups ||--o{ expenses : ""
  groups ||--o{ settlements : ""
  groups ||--o{ activity_log : ""
  expenses ||--|{ expense_splits : ""
  expenses ||--o{ expense_receipts : ""
  expenses ||--o{ expense_comments : ""
  categories ||--o{ expenses : ""
  categories ||--o{ group_budgets : ""
  currencies ||--o{ expenses : ""
  currencies ||--o{ exchange_rates : ""
```

Ayrıntılı dokümanlar:

- [Plan](docs/PLAN.md): amaç, rol matrisi, iş kuralları, ekranlar
- [Gereksinimler](docs/GEREKSINIMLER.md): gereksinim, prompt, kod ve test eşleşmesi
- [Mimari](docs/MIMARI.md): katmanlar, veri akışı, kararlar
- [Veritabanı](docs/VERITABANI.md): tablolar, alanlar, RPC'ler
- [Yetkilendirme](docs/YETKILENDIRME.md): oturum, roller, tablo bazında izinler

## Test

```sh
flutter analyze
flutter test                  # hesap motoru, kurallar, ekranlar
supabase/tests/run.sh         # RLS ve RPC, yerel PostgreSQL ister
node --test supabase/tests/rate_test.ts
```

Veri katmanı gerçek bir Supabase'e karşı da test edilir. Docker gerekir:

```sh
supabase start
eval "$(supabase status -o env | grep -E '^(API_URL|ANON_KEY)=')"
flutter test integration --concurrency 1 \
  --dart-define=SUPABASE_URL=$API_URL --dart-define=SUPABASE_KEY=$ANON_KEY
```

CI her pull request'te bunların hepsini çalıştırır ve APK'yı artifact olarak yükler. APK'nın bağlanacağı proje `SUPABASE_URL` ve `SUPABASE_KEY` repo değişkenlerinden okunur, biri eksikse APK derlenmez. Ekran görüntülerini yenilemek için:

```sh
flutter test tool/screenshots_test.dart --update-goldens
```

## Prompt Driven Development

Proje promptlarla geliştirilir: önce ne istendiği ve nasıl doğrulanacağı yazılır, kod ondan çıkar. Promptlar konu klasörlerine ayrılmıştır, her özelliğin kendi promptu vardır. Dizin ve kurallar [prompts/](prompts/README.md) içinde.

## Bilinen sınırlar

- Ödeme bildirimleri uygulama içindedir, push bildirimi yoktur.
- Hesapsız eklenen kişi sonradan hesap açarsa eski kaydı o hesaba bağlanmaz.
- Bir harcamayı tek kişi öder. İki kişi ödediyse iki harcama girilir.
- Gruplar bütün geçmişiyle yüklenir. Binlerce harcamalı gruplarda sayfalama gerekir.
- APK debug anahtarıyla imzalıdır. Mağazaya çıkmadan önce kendi imza anahtarın gerekir.

## Lisanslar

Yazı tipi [Familjen Grotesk](assets/fonts/OFL.txt), SIL Open Font License 1.1.
