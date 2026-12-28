# 06 · Ekranlar

## Bağlam
Hesap motoru, tasarım sistemi ve veri katmanı hazır. Ekran listesi `docs/PLAN.md` içinde.

## İstek
22 ekranı yaz. Kritik akışlar:
1. **Harcama ekle:** önce tutar, sonra ne olduğu. Bölüşüm değiştikçe kişi başı pay canlı görünür. Döviz seçilirse çevrilmiş tutar ve kur gösterilir.
2. **Hesaplaşma:** adisyon üzerinde "kim kime ne kadar". Kullanıcının kendi transferinden tek dokunuşla ödeme kaydına geçilir, alıcının IBAN'ı kopyalanabilir.
3. **Onay:** bekleyen ödeme alıcıya grup ekranında görünür, oradan onaylar veya reddeder.

## Kısıtlar
- Yetkisi olmayan kullanıcı eylemi görmez, yine de backend reddederse anlaşılır bir mesaj görür.
- Geri alınamayan işlemler onay ister.
- Kaydet butonu hata varken neyin eksik olduğunu söyler.

## Kabul kriterleri
- Harcama ekle → bakiye değişir → öde → onayla akışı baştan sona çalışıyor.
- 360 dp genişlikte ve 1,3 kat yazı boyutunda taşma yok.
