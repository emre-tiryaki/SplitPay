# 02.02 · Rol fonksiyonları

## Bağlam
Politikalar ve RPC'ler aynı soruyu soruyor: çağıran bu grupta kim? `group_members` politikası tabloyu doğrudan sorgularsa sonsuz döngüye girer.

## İstek
`my_role`, `can_write`, `is_manager`, `can_edit_expense`, `shares_group` ve `is_active_member` fonksiyonlarını yaz.

## Kısıtlar
- Üye olmayan veya gruptan ayrılmış kişi hiçbir yetki almaz.
- Harcamayı yönetici ve sahip ya da yazma yetkisi süren kaydı giren kişi düzenler.

## Kabul kriterleri
- Yetki kuralı tek yerde duruyor, politikalar ve RPC'ler onu çağırıyor.
