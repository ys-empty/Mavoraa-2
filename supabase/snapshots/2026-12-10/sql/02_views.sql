-- Snapshot dua view aplikasi dari database live.

CREATE OR REPLACE VIEW public.view_katalog_produk
WITH (security_invoker=true)
AS
SELECT p.id_produk,
       p.id_mahasiswa,
       p.id_kategori,
       k.nama_kategori,
       p.nama_produk,
       p.deskripsi,
       p.harga,
       p.stok,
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
           FROM public.gambar_produk gp
           WHERE gp.id_produk = p.id_produk
           ORDER BY gp.urutan
           LIMIT 1
       ) AS foto_utama
FROM public.produk p
JOIN public.kategori k ON k.id_kategori = p.id_kategori
JOIN public.profil_pengguna pg ON pg.id_mahasiswa = p.id_mahasiswa
LEFT JOIN public.toko t ON t.id_mahasiswa = p.id_mahasiswa
WHERE p.status_produk::text = ANY (ARRAY['tersedia'::character varying, 'terjual'::character varying]::text[]);

COMMENT ON VIEW public.view_katalog_produk IS 'View baca katalog produk. Menggunakan security_invoker agar hak akses dan RLS tabel sumber tetap berlaku.';

CREATE OR REPLACE VIEW public.view_profil_penjual
WITH (security_invoker=true)
AS
SELECT pg.id_mahasiswa,
       pg.nama_tampilan,
       pg.username,
       pg.bio AS bio_pengguna,
       pg.foto_profil_path,
       t.nama_toko,
       t.bio AS bio_toko,
       t.nomor_whatsapp,
       t.alamat,
       t.foto_toko_path,
       t.latitude,
       t.longitude
FROM public.profil_pengguna pg
LEFT JOIN public.toko t ON t.id_mahasiswa = pg.id_mahasiswa;

COMMENT ON VIEW public.view_profil_penjual IS 'View baca profil penjual. Menggunakan security_invoker agar hak akses dan RLS tabel sumber tetap berlaku.';
