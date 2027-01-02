# 06.08 · Ödeme ve onay

## Bağlam
Para bankadan gider, uygulama yalnızca kaydını tutar. Kullanıcı bunu yanlış anlamamalı.

## İstek
Borçlu ve alıcı için ödeme kayıt ekranını yaz. Bekleyen ödeme alıcıya grup ekranında görünsün, oradan onaylasın veya reddetsin.

## Kısıtlar
- Tutar önerilen transferle dolu gelir ve değiştirilebilir.
- Borçlu alıcının IBAN'ını görür ve kopyalar.
- Ekran, SplitPay'in para göndermediğini söyler.

## Kabul kriterleri
- Harcama ekle → bakiye değişir → öde → onayla akışı baştan sona çalışıyor.

## Veri
`record_settlement` ve `decide_settlement` RPC'leri `settlements` tablosuna yazar. IBAN `payment_methods` tablosundan okunur.

## Yetki
Kaydı ödemenin tarafları açar, hesapsız kişinin ödemesini yazma yetkisi olan herkes açar. Yalnızca alıcı onaylar.

## Hata ve doğrulama
- Tutar sıfırdan büyük olmalıdır.
- `not_allowed`, `not_a_member` ve `already_decided` Türkçe mesaja çevrilir.

## Test senaryoları
- Harcama, ödeme ve onay akışı: `test/app_test.dart`, "add an expense, pay the debt, approve it".
- Borçlu kendi ödemesini onaylayamaz: `supabase/tests/policies_test.sql`, "payer cannot approve their own payment".
