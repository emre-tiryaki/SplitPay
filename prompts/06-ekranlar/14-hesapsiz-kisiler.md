# 06.14 · Hesapsız kişiler

## Bağlam
Masadaki kişilerin çoğu uygulamayı kurmamış olabilir. Hesap yine de hemen bölünmeli.

## İstek
Grup kurarken, harcama eklerken ve üyeler ekranında ad yazarak kişi ekle. Hesaplaşmada onların ödemesini kaydet.

## Kısıtlar
- Harcama formundan eklenen kişi o harcamanın bölüşümüne hemen girer, formda yazılanlar kaybolmaz.
- Üyeler ekranında "Hesabı yok" yazar. Rol işlemleri görünmez, ad değiştirme ve çıkarma görünür.
- Hesapsız alıcıya ödemede onay ve IBAN'dan söz edilmez.
- Geçmiş, hesapsız birinin ödemesinde iki tarafın da adını yazar.

## Kabul kriterleri
- Tek hesapla grup kurma → harcama ekleme → borcu kapatma akışı baştan sona çalışıyor.

## Veri
Hesapsız kişi, `guest_of` sütunu dolu bir `profiles` satırı ve bir `group_members` satırıdır. `add_guest` ve `rename_guest` RPC'leri yazar.

## Yetki
Sahip, yönetici ve üye kişi ekler. Adı sahip ve yönetici değiştirir. Hesapsız kişinin rolü değiştirilemez.

## Hata ve doğrulama
- Ad 1-60 karakterdir ve grupta tektir. `name_taken` ayırt edici bir ad ister.

## Test senaryoları
- Tek hesapla bütün akış: `test/app_test.dart`, "split a bill with people who have no account".
- Hesapsız kişi rol almaz: `test/app_test.dart`, "a person without an account can be renamed but gets no role".
