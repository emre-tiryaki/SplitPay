# 07.02 · Widget testleri

## Bağlam
Tek tek doğru çalışan parçalar, akışın çalıştığını göstermez.

## İstek
Harcama, ödeme ve onay akışını baştan sona test et. Ekranlardaki her kaydetme, silme ve yetki değiştirme eylemini düğmesinden başlatarak sına. Bütün ekranları dar ekranda ve büyük yazıyla aç.

## Kısıtlar
- Testler gerçek yazı tipini yükler, yoksa taşma ölçümü yanıltır.
- Saat sabittir.

## Kabul kriterleri
- Açık ve koyu temada, 360 dp genişlikte ve 1,3 kat yazıda hiçbir ekran taşmıyor.
- Silme ve ayrılma onaydan sonra gerçekleşiyor, reddedilen işlemin nedeni ekranda yazıyor.
- İzleyicinin yazma eylemlerini görmediği sınanıyor.
