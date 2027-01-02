# 06.01 · Karşılama ve oturum

## Bağlam
Kullanıcı uygulamanın ne yaptığını hesap açmadan önce anlamalı.

## İstek
Karşılama, giriş, kayıt ve şifre sıfırlama ekranlarını yaz. Karşılamada üçe bölünen bir adisyon göster.

## Kısıtlar
- Karşılama, arkadaşların hesap açmasının gerekmediğini söyler.
- Şifre en az 8 karakterdir. Sıfırlama, e-postayla gelen tek kullanımlık kodla yapılır.
- Sıfırlama ekranı, adresin kayıtlı olup olmadığını söylemez.

## Kabul kriterleri
- Ana eylemler küçük ekranda da kaydırmadan görünüyor.

## Veri
`profiles` satırını kayıt sırasında `on_auth_user_created` trigger'ı açar. Oturumu Supabase Auth yönetir: `signIn`, `signUp`, `requestPasswordCode`, `resetPassword`.

## Yetki
Oturum gerekmez. Oturumu açık olan kişi bu ekranlara gelemez, gruplara yönlenir.

## Hata ve doğrulama
- Boş ad ve şifre, geçersiz e-posta ve kısa şifre alanın altında söylenir.
- `invalid_credentials`, `user_already_exists`, `weak_password`, `otp_expired`, `rate_limited`, `offline` Türkçe mesaja çevrilir.

## Test senaryoları
- Doğru bilgilerle giriş yapınca gruplar açılır: `test/app_test.dart`, "signing in opens the groups".
- Yeni şifreyle giriş yapılır: `integration/supabase_test.dart`, "sign in and password reset".
- Kayıt ve çıkış: `test/actions_test.dart`, "sign up and sign out".
