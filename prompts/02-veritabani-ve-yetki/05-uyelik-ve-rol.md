# 02.05 · Üyelik ve rol

## Bağlam
Rol değişikliği ve ayrılma, hesabı açık bırakabilecek işlemlerdir.

## İstek
Rol değiştiren, sahipliği devreden ve üyeyi gruptan çıkaran RPC'leri yaz.

## Kısıtlar
- Kimse kendi rolünü değiştiremez. Yönetici yalnızca üye ve izleyici rolleri arasında değişiklik yapar.
- Sahiplik devredilince eski sahip yönetici olur. Sahip devretmeden ayrılamaz.
- Bakiyesi sıfır olmayan veya bekleyen ödemesi olan kişi ayrılamaz ve çıkarılamaz.
- Aynı gruptaki eş zamanlı rol değişiklikleri sıraya girer.

## Kabul kriterleri
- Reddedilen her durum kendi hata kodunu veriyor: `owner_cannot_leave`, `balance_not_zero`, `settlement_pending`.
