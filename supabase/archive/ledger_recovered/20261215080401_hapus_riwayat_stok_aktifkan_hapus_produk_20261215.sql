
BEGIN;

-- Hapus tabel riwayat inventaris yang tidak digunakan aplikasi.
-- Pemeriksaan sebelum migrasi menunjukkan tabel ini berisi 0 baris.
DROP TABLE IF EXISTS public.riwayat_stok;

-- Policy produk_delete_own tetap menjadi pembatas kepemilikan:
-- id_mahasiswa harus sama dengan auth.uid() dan akun harus aktif.
GRANT DELETE ON TABLE public.produk TO authenticated;

COMMIT;
;
