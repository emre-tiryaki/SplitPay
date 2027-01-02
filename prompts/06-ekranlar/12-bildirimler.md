# 06.12 · Bildirimler

## Bağlam
Ödeme onayı gibi işler, kullanıcı fark etmezse askıda kalır.

## İstek
Kullanıcıyı ilgilendiren olayları listele. Okunmamış sayısını alt çubukta göster.

## Kısıtlar
- Bildirimler uygulama içindedir, push bildirimi gönderilmez.
- Satıra dokununca ilgili grup açılır. Tümü tek dokunuşla okundu sayılır.

## Kabul kriterleri
- Her olay türü tam bir Türkçe cümle olarak okunuyor.

## Veri
`notifications` tablosundan son 100 kayıt. Okundu bilgisi `read_at` sütunudur. Kayıtları `log_event` üretir.

## Yetki
Kişi yalnızca kendi bildirimlerini okur ve yalnızca `read_at` sütununu değiştirir.

## Hata ve doğrulama
- Okundu işareti konamazsa hata mesajı çıkar, liste yerinde kalır.

## Test senaryoları
- Bildirim ilgili kişilere gider, işlemi yapana gitmez: `test/fake_repository_test.dart`, "notifications reach the people involved, not the actor".
- Başkasının bildirimi okunamaz: `supabase/tests/policies_test.sql`, "notifications are private".
