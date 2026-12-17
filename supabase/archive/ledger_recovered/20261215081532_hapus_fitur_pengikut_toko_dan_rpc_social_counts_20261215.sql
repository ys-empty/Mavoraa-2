
BEGIN;

-- Hapus RPC yang hanya menghitung pengikut dan toko yang diikuti.
DROP FUNCTION IF EXISTS public.get_mavora_social_counts();

-- Hapus seluruh relasi mengikuti toko.
-- Policy RLS, grant, indeks, dan foreign key milik tabel ikut dihapus.
DROP TABLE IF EXISTS public.pengikut_toko;

COMMIT;
;
