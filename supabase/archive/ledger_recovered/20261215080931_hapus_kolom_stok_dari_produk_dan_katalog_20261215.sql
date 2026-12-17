
BEGIN;

-- View katalog harus dibuat ulang karena PostgreSQL tidak mengizinkan
-- CREATE OR REPLACE VIEW menghapus kolom output yang sudah ada.
DROP VIEW public.view_katalog_produk;

-- Hapus kolom stok dan constraint inventaris dari tabel produk.
ALTER TABLE public.produk
  DROP COLUMN stok;

-- Katalog tetap mempertahankan seluruh informasi produk dan toko,
-- tetapi tidak lagi mengekspos kolom stok.
CREATE VIEW public.view_katalog_produk
WITH (security_invoker = true)
AS
SELECT
    p.id_produk,
    p.id_mahasiswa,
    p.id_kategori,
    k.nama_kategori,
    p.nama_produk,
    p.deskripsi,
    p.harga,
    p.kondisi,
    p.lokasi_cod,
    p.status_produk,
    p.jumlah_dilihat,
    p.dibuat_pada,
    p.diperbarui_pada,
    pg.nama_tampilan AS nama_penjual,
    pg.username AS username_penjual,
    pg.bio AS bio_penjual,
    pg.foto_profil_path,
    t.nama_toko,
    t.nomor_whatsapp AS whatsapp_penjual,
    t.alamat AS alamat_toko,
    t.latitude AS latitude_toko,
    t.longitude AS longitude_toko,
    t.foto_toko_path,
    (
        SELECT gp.storage_path
        FROM public.gambar_produk AS gp
        WHERE gp.id_produk = p.id_produk
        ORDER BY gp.urutan
        LIMIT 1
    ) AS foto_utama,
    t.id_toko
FROM public.produk AS p
JOIN public.kategori AS k
  ON k.id_kategori = p.id_kategori
JOIN public.profil_pengguna AS pg
  ON pg.id_mahasiswa = p.id_mahasiswa
LEFT JOIN public.toko AS t
  ON t.id_mahasiswa = p.id_mahasiswa
WHERE p.status_produk IN ('tersedia', 'terjual');

COMMENT ON VIEW public.view_katalog_produk IS
'View baca katalog produk tanpa data stok. Menggunakan security_invoker agar hak akses dan RLS tabel sumber tetap berlaku.';

GRANT SELECT ON public.view_katalog_produk TO authenticated;
GRANT SELECT ON public.view_katalog_produk TO service_role;

COMMENT ON TABLE public.produk IS
'Menyimpan informasi inti produk yang ditawarkan mahasiswa pada katalog Mavora. Produk tidak menggunakan pencatatan stok.';

COMMIT;
;
