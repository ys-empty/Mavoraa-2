
-- Hapus hanya dua fungsi pemicu lama yang sudah tidak memiliki dependensi aktif.
-- Keduanya tidak terpasang pada trigger, tidak dipanggil policy/fungsi lain,
-- dan tidak dapat dipanggil role anon maupun authenticated.

DROP FUNCTION public.after_pesan_insert();
DROP FUNCTION public.reset_product_moderation_on_edit();
;
