
CREATE OR REPLACE VIEW public.view_profil_penjual
WITH (security_invoker = true)
AS
SELECT
    pg.id_mahasiswa,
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
    t.longitude,
    t.id_toko,
    t.status AS status_toko
FROM public.profil_pengguna AS pg
LEFT JOIN public.toko AS t
    ON t.id_mahasiswa = pg.id_mahasiswa;

COMMENT ON VIEW public.view_profil_penjual IS
'View baca profil penjual dan toko berdasarkan ID mahasiswa atau ID toko. Menggunakan security_invoker agar hak akses dan RLS tabel sumber tetap berlaku.';

COMMENT ON COLUMN public.view_profil_penjual.id_toko IS
'Identitas toko untuk membuka halaman profil toko secara langsung. NULL jika mahasiswa belum memiliki toko.';

COMMENT ON COLUMN public.view_profil_penjual.status_toko IS
'Status operasional toko, aktif atau nonaktif.';
;
