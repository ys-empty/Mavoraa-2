-- Snapshot RLS, policies dan izin akses dari database live.
-- Public: 27 policy. Storage: 3 policy khusus bucket mavora-public.

CREATE SCHEMA IF NOT EXISTS private;
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
GRANT USAGE ON SCHEMA storage TO anon, authenticated, service_role;
GRANT USAGE ON SCHEMA private TO authenticated, service_role;
REVOKE ALL ON SCHEMA private FROM anon;

-- Aktifkan RLS pada seluruh tabel aplikasi.
ALTER TABLE public.favorit ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.gambar_produk ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.kata_terlarang ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.kategori ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mahasiswa ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifikasi ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pengikut_toko ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.percakapan ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pesan ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.produk ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profil_pengguna ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.riwayat_stok ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.toko ENABLE ROW LEVEL SECURITY;

-- Cabut akses tabel langsung dari anon.
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM anon;

-- Hak tabel untuk authenticated.
GRANT DELETE ON TABLE public.favorit TO authenticated;
GRANT INSERT ON TABLE public.favorit TO authenticated;
GRANT SELECT ON TABLE public.favorit TO authenticated;
GRANT DELETE ON TABLE public.gambar_produk TO authenticated;
GRANT INSERT ON TABLE public.gambar_produk TO authenticated;
GRANT SELECT ON TABLE public.gambar_produk TO authenticated;
GRANT SELECT ON TABLE public.kategori TO authenticated;
GRANT SELECT ON TABLE public.mahasiswa TO authenticated;
GRANT SELECT ON TABLE public.notifikasi TO authenticated;
GRANT DELETE ON TABLE public.pengikut_toko TO authenticated;
GRANT INSERT ON TABLE public.pengikut_toko TO authenticated;
GRANT SELECT ON TABLE public.pengikut_toko TO authenticated;
GRANT INSERT ON TABLE public.percakapan TO authenticated;
GRANT SELECT ON TABLE public.percakapan TO authenticated;
GRANT INSERT ON TABLE public.pesan TO authenticated;
GRANT SELECT ON TABLE public.pesan TO authenticated;
GRANT SELECT ON TABLE public.produk TO authenticated;
GRANT SELECT ON TABLE public.profil_pengguna TO authenticated;
GRANT SELECT ON TABLE public.riwayat_stok TO authenticated;
GRANT SELECT ON TABLE public.toko TO authenticated;
GRANT SELECT ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT ON TABLE public.view_profil_penjual TO authenticated;

-- Hak kolom untuk authenticated (sesuai katalog information_schema saat snapshot).
GRANT INSERT (dibuat_pada) ON TABLE public.favorit TO authenticated;
GRANT SELECT (dibuat_pada) ON TABLE public.favorit TO authenticated;
GRANT INSERT (id_mahasiswa) ON TABLE public.favorit TO authenticated;
GRANT SELECT (id_mahasiswa) ON TABLE public.favorit TO authenticated;
GRANT INSERT (id_produk) ON TABLE public.favorit TO authenticated;
GRANT SELECT (id_produk) ON TABLE public.favorit TO authenticated;

GRANT INSERT (dibuat_pada) ON TABLE public.gambar_produk TO authenticated;
GRANT SELECT (dibuat_pada) ON TABLE public.gambar_produk TO authenticated;
GRANT INSERT (id_gambar) ON TABLE public.gambar_produk TO authenticated;
GRANT SELECT (id_gambar) ON TABLE public.gambar_produk TO authenticated;
GRANT INSERT (id_produk) ON TABLE public.gambar_produk TO authenticated;
GRANT SELECT (id_produk) ON TABLE public.gambar_produk TO authenticated;
GRANT INSERT (storage_path) ON TABLE public.gambar_produk TO authenticated;
GRANT SELECT (storage_path) ON TABLE public.gambar_produk TO authenticated;
GRANT INSERT (urutan) ON TABLE public.gambar_produk TO authenticated;
GRANT SELECT (urutan) ON TABLE public.gambar_produk TO authenticated;

GRANT SELECT (deskripsi) ON TABLE public.kategori TO authenticated;
GRANT SELECT (dibuat_pada) ON TABLE public.kategori TO authenticated;
GRANT SELECT (diperbarui_pada) ON TABLE public.kategori TO authenticated;
GRANT SELECT (id_kategori) ON TABLE public.kategori TO authenticated;
GRANT SELECT (nama_kategori) ON TABLE public.kategori TO authenticated;
GRANT SELECT (slug) ON TABLE public.kategori TO authenticated;
GRANT SELECT (status) ON TABLE public.kategori TO authenticated;
GRANT SELECT (urutan) ON TABLE public.kategori TO authenticated;

GRANT SELECT (dibuat_pada) ON TABLE public.mahasiswa TO authenticated;
GRANT SELECT (diperbarui_pada) ON TABLE public.mahasiswa TO authenticated;
GRANT UPDATE (diperbarui_pada) ON TABLE public.mahasiswa TO authenticated;
GRANT SELECT (email) ON TABLE public.mahasiswa TO authenticated;
GRANT SELECT (email_terverifikasi_pada) ON TABLE public.mahasiswa TO authenticated;
GRANT SELECT (id) ON TABLE public.mahasiswa TO authenticated;
GRANT SELECT (nama) ON TABLE public.mahasiswa TO authenticated;
GRANT UPDATE (nama) ON TABLE public.mahasiswa TO authenticated;
GRANT SELECT (nim) ON TABLE public.mahasiswa TO authenticated;
GRANT SELECT (nomor_whatsapp) ON TABLE public.mahasiswa TO authenticated;
GRANT UPDATE (nomor_whatsapp) ON TABLE public.mahasiswa TO authenticated;
GRANT SELECT (status) ON TABLE public.mahasiswa TO authenticated;

GRANT SELECT (data) ON TABLE public.notifikasi TO authenticated;
GRANT SELECT (dibaca_pada) ON TABLE public.notifikasi TO authenticated;
GRANT UPDATE (dibaca_pada) ON TABLE public.notifikasi TO authenticated;
GRANT SELECT (dibuat_pada) ON TABLE public.notifikasi TO authenticated;
GRANT SELECT (id_mahasiswa) ON TABLE public.notifikasi TO authenticated;
GRANT SELECT (id_notifikasi) ON TABLE public.notifikasi TO authenticated;
GRANT SELECT (isi) ON TABLE public.notifikasi TO authenticated;
GRANT SELECT (jenis) ON TABLE public.notifikasi TO authenticated;
GRANT SELECT (judul) ON TABLE public.notifikasi TO authenticated;

GRANT INSERT (dibuat_pada) ON TABLE public.pengikut_toko TO authenticated;
GRANT SELECT (dibuat_pada) ON TABLE public.pengikut_toko TO authenticated;
GRANT INSERT (id_mahasiswa) ON TABLE public.pengikut_toko TO authenticated;
GRANT SELECT (id_mahasiswa) ON TABLE public.pengikut_toko TO authenticated;
GRANT INSERT (id_toko) ON TABLE public.pengikut_toko TO authenticated;
GRANT SELECT (id_toko) ON TABLE public.pengikut_toko TO authenticated;

GRANT INSERT (dibuat_pada) ON TABLE public.percakapan TO authenticated;
GRANT SELECT (dibuat_pada) ON TABLE public.percakapan TO authenticated;
GRANT INSERT (diperbarui_pada) ON TABLE public.percakapan TO authenticated;
GRANT SELECT (diperbarui_pada) ON TABLE public.percakapan TO authenticated;
GRANT INSERT (id_pembeli) ON TABLE public.percakapan TO authenticated;
GRANT SELECT (id_pembeli) ON TABLE public.percakapan TO authenticated;
GRANT INSERT (id_penjual) ON TABLE public.percakapan TO authenticated;
GRANT SELECT (id_penjual) ON TABLE public.percakapan TO authenticated;
GRANT INSERT (id_percakapan) ON TABLE public.percakapan TO authenticated;
GRANT SELECT (id_percakapan) ON TABLE public.percakapan TO authenticated;
GRANT INSERT (id_produk) ON TABLE public.percakapan TO authenticated;
GRANT SELECT (id_produk) ON TABLE public.percakapan TO authenticated;
GRANT INSERT (pesan_terakhir) ON TABLE public.percakapan TO authenticated;
GRANT SELECT (pesan_terakhir) ON TABLE public.percakapan TO authenticated;
GRANT INSERT (pesan_terakhir_pada) ON TABLE public.percakapan TO authenticated;
GRANT SELECT (pesan_terakhir_pada) ON TABLE public.percakapan TO authenticated;

GRANT INSERT (dibaca_pada) ON TABLE public.pesan TO authenticated;
GRANT SELECT (dibaca_pada) ON TABLE public.pesan TO authenticated;
GRANT UPDATE (dibaca_pada) ON TABLE public.pesan TO authenticated;
GRANT INSERT (dibuat_pada) ON TABLE public.pesan TO authenticated;
GRANT SELECT (dibuat_pada) ON TABLE public.pesan TO authenticated;
GRANT INSERT (dihapus_pada) ON TABLE public.pesan TO authenticated;
GRANT SELECT (dihapus_pada) ON TABLE public.pesan TO authenticated;
GRANT UPDATE (dihapus_pada) ON TABLE public.pesan TO authenticated;
GRANT INSERT (id_pengirim) ON TABLE public.pesan TO authenticated;
GRANT SELECT (id_pengirim) ON TABLE public.pesan TO authenticated;
GRANT INSERT (id_percakapan) ON TABLE public.pesan TO authenticated;
GRANT SELECT (id_percakapan) ON TABLE public.pesan TO authenticated;
GRANT INSERT (id_pesan) ON TABLE public.pesan TO authenticated;
GRANT SELECT (id_pesan) ON TABLE public.pesan TO authenticated;
GRANT INSERT (isi_pesan) ON TABLE public.pesan TO authenticated;
GRANT SELECT (isi_pesan) ON TABLE public.pesan TO authenticated;

GRANT INSERT (deskripsi) ON TABLE public.produk TO authenticated;
GRANT SELECT (deskripsi) ON TABLE public.produk TO authenticated;
GRANT UPDATE (deskripsi) ON TABLE public.produk TO authenticated;
GRANT SELECT (dibuat_pada) ON TABLE public.produk TO authenticated;
GRANT SELECT (diperbarui_pada) ON TABLE public.produk TO authenticated;
GRANT UPDATE (diperbarui_pada) ON TABLE public.produk TO authenticated;
GRANT INSERT (harga) ON TABLE public.produk TO authenticated;
GRANT SELECT (harga) ON TABLE public.produk TO authenticated;
GRANT UPDATE (harga) ON TABLE public.produk TO authenticated;
GRANT INSERT (id_kategori) ON TABLE public.produk TO authenticated;
GRANT SELECT (id_kategori) ON TABLE public.produk TO authenticated;
GRANT UPDATE (id_kategori) ON TABLE public.produk TO authenticated;
GRANT INSERT (id_mahasiswa) ON TABLE public.produk TO authenticated;
GRANT SELECT (id_mahasiswa) ON TABLE public.produk TO authenticated;
GRANT SELECT (id_produk) ON TABLE public.produk TO authenticated;
GRANT SELECT (jumlah_dilihat) ON TABLE public.produk TO authenticated;
GRANT INSERT (kondisi) ON TABLE public.produk TO authenticated;
GRANT SELECT (kondisi) ON TABLE public.produk TO authenticated;
GRANT UPDATE (kondisi) ON TABLE public.produk TO authenticated;
GRANT INSERT (lokasi_cod) ON TABLE public.produk TO authenticated;
GRANT SELECT (lokasi_cod) ON TABLE public.produk TO authenticated;
GRANT UPDATE (lokasi_cod) ON TABLE public.produk TO authenticated;
GRANT INSERT (nama_produk) ON TABLE public.produk TO authenticated;
GRANT SELECT (nama_produk) ON TABLE public.produk TO authenticated;
GRANT UPDATE (nama_produk) ON TABLE public.produk TO authenticated;
GRANT SELECT (status_produk) ON TABLE public.produk TO authenticated;
GRANT UPDATE (status_produk) ON TABLE public.produk TO authenticated;
GRANT INSERT (stok) ON TABLE public.produk TO authenticated;
GRANT SELECT (stok) ON TABLE public.produk TO authenticated;
GRANT UPDATE (stok) ON TABLE public.produk TO authenticated;

GRANT SELECT (bio) ON TABLE public.profil_pengguna TO authenticated;
GRANT UPDATE (bio) ON TABLE public.profil_pengguna TO authenticated;
GRANT SELECT (dibuat_pada) ON TABLE public.profil_pengguna TO authenticated;
GRANT SELECT (diperbarui_pada) ON TABLE public.profil_pengguna TO authenticated;
GRANT UPDATE (diperbarui_pada) ON TABLE public.profil_pengguna TO authenticated;
GRANT SELECT (foto_profil_path) ON TABLE public.profil_pengguna TO authenticated;
GRANT UPDATE (foto_profil_path) ON TABLE public.profil_pengguna TO authenticated;
GRANT SELECT (id_mahasiswa) ON TABLE public.profil_pengguna TO authenticated;
GRANT SELECT (nama_tampilan) ON TABLE public.profil_pengguna TO authenticated;
GRANT UPDATE (nama_tampilan) ON TABLE public.profil_pengguna TO authenticated;
GRANT SELECT (panduan_selesai) ON TABLE public.profil_pengguna TO authenticated;
GRANT UPDATE (panduan_selesai) ON TABLE public.profil_pengguna TO authenticated;
GRANT SELECT (username) ON TABLE public.profil_pengguna TO authenticated;
GRANT UPDATE (username) ON TABLE public.profil_pengguna TO authenticated;

GRANT SELECT (catatan) ON TABLE public.riwayat_stok TO authenticated;
GRANT SELECT (dibuat_pada) ON TABLE public.riwayat_stok TO authenticated;
GRANT SELECT (id_mahasiswa) ON TABLE public.riwayat_stok TO authenticated;
GRANT SELECT (id_produk) ON TABLE public.riwayat_stok TO authenticated;
GRANT SELECT (id_riwayat_stok) ON TABLE public.riwayat_stok TO authenticated;
GRANT SELECT (jenis_perubahan) ON TABLE public.riwayat_stok TO authenticated;
GRANT SELECT (jumlah_perubahan) ON TABLE public.riwayat_stok TO authenticated;
GRANT SELECT (stok_sebelum) ON TABLE public.riwayat_stok TO authenticated;
GRANT SELECT (stok_sesudah) ON TABLE public.riwayat_stok TO authenticated;

GRANT INSERT (alamat) ON TABLE public.toko TO authenticated;
GRANT SELECT (alamat) ON TABLE public.toko TO authenticated;
GRANT UPDATE (alamat) ON TABLE public.toko TO authenticated;
GRANT INSERT (bio) ON TABLE public.toko TO authenticated;
GRANT SELECT (bio) ON TABLE public.toko TO authenticated;
GRANT UPDATE (bio) ON TABLE public.toko TO authenticated;
GRANT SELECT (dibuat_pada) ON TABLE public.toko TO authenticated;
GRANT SELECT (diperbarui_pada) ON TABLE public.toko TO authenticated;
GRANT UPDATE (diperbarui_pada) ON TABLE public.toko TO authenticated;
GRANT INSERT (foto_toko_path) ON TABLE public.toko TO authenticated;
GRANT SELECT (foto_toko_path) ON TABLE public.toko TO authenticated;
GRANT UPDATE (foto_toko_path) ON TABLE public.toko TO authenticated;
GRANT INSERT (id_mahasiswa) ON TABLE public.toko TO authenticated;
GRANT SELECT (id_mahasiswa) ON TABLE public.toko TO authenticated;
GRANT SELECT (id_toko) ON TABLE public.toko TO authenticated;
GRANT INSERT (latitude) ON TABLE public.toko TO authenticated;
GRANT SELECT (latitude) ON TABLE public.toko TO authenticated;
GRANT UPDATE (latitude) ON TABLE public.toko TO authenticated;
GRANT INSERT (longitude) ON TABLE public.toko TO authenticated;
GRANT SELECT (longitude) ON TABLE public.toko TO authenticated;
GRANT UPDATE (longitude) ON TABLE public.toko TO authenticated;
GRANT INSERT (nama_toko) ON TABLE public.toko TO authenticated;
GRANT SELECT (nama_toko) ON TABLE public.toko TO authenticated;
GRANT UPDATE (nama_toko) ON TABLE public.toko TO authenticated;
GRANT INSERT (nomor_whatsapp) ON TABLE public.toko TO authenticated;
GRANT SELECT (nomor_whatsapp) ON TABLE public.toko TO authenticated;
GRANT UPDATE (nomor_whatsapp) ON TABLE public.toko TO authenticated;
GRANT SELECT (status) ON TABLE public.toko TO authenticated;

-- Hak kolom pada view (SELECT only untuk authenticated).
GRANT SELECT (alamat_toko) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (bio_penjual) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (deskripsi) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (dibuat_pada) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (diperbarui_pada) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (foto_profil_path) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (foto_toko_path) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (foto_utama) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (harga) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (id_kategori) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (id_mahasiswa) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (id_produk) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (jumlah_dilihat) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (kondisi) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (latitude_toko) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (lokasi_cod) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (longitude_toko) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (nama_kategori) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (nama_penjual) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (nama_produk) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (nama_toko) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (status_produk) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (stok) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (username_penjual) ON TABLE public.view_katalog_produk TO authenticated;
GRANT SELECT (whatsapp_penjual) ON TABLE public.view_katalog_produk TO authenticated;

GRANT SELECT (alamat) ON TABLE public.view_profil_penjual TO authenticated;
GRANT SELECT (bio_pengguna) ON TABLE public.view_profil_penjual TO authenticated;
GRANT SELECT (bio_toko) ON TABLE public.view_profil_penjual TO authenticated;
GRANT SELECT (foto_profil_path) ON TABLE public.view_profil_penjual TO authenticated;
GRANT SELECT (foto_toko_path) ON TABLE public.view_profil_penjual TO authenticated;
GRANT SELECT (id_mahasiswa) ON TABLE public.view_profil_penjual TO authenticated;
GRANT SELECT (latitude) ON TABLE public.view_profil_penjual TO authenticated;
GRANT SELECT (longitude) ON TABLE public.view_profil_penjual TO authenticated;
GRANT SELECT (nama_tampilan) ON TABLE public.view_profil_penjual TO authenticated;
GRANT SELECT (nama_toko) ON TABLE public.view_profil_penjual TO authenticated;
GRANT SELECT (nomor_whatsapp) ON TABLE public.view_profil_penjual TO authenticated;
GRANT SELECT (username) ON TABLE public.view_profil_penjual TO authenticated;

-- service_role adalah role administratif Supabase. Pada project sumber role ini memiliki hak penuh ke tabel aplikasi.
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO service_role;

-- ============================================================
-- POLICY RLS PUBLIC (24)
-- ============================================================

CREATE POLICY favorit_own_all ON public.favorit AS permissive FOR ALL TO authenticated
USING (((id_mahasiswa = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif)))
WITH CHECK (((id_mahasiswa = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif)));

CREATE POLICY gambar_produk_delete_owner ON public.gambar_produk AS permissive FOR DELETE TO authenticated
USING (((SELECT private.akun_aktif() AS akun_aktif) AND EXISTS (SELECT 1 FROM public.produk p WHERE p.id_produk = gambar_produk.id_produk AND p.id_mahasiswa = (SELECT auth.uid() AS uid))));

CREATE POLICY gambar_produk_insert_owner ON public.gambar_produk AS permissive FOR INSERT TO authenticated
WITH CHECK (((SELECT private.akun_aktif() AS akun_aktif) AND storage_path LIKE (((SELECT auth.uid() AS uid)::text || '/produk/'::text) || id_produk::text || '/%'::text) AND EXISTS (SELECT 1 FROM public.produk p WHERE p.id_produk = gambar_produk.id_produk AND p.id_mahasiswa = (SELECT auth.uid() AS uid))));

CREATE POLICY gambar_produk_read_visible ON public.gambar_produk AS permissive FOR SELECT TO authenticated
USING (EXISTS (SELECT 1 FROM public.produk p WHERE p.id_produk = gambar_produk.id_produk AND (p.status_produk::text = ANY (ARRAY['tersedia'::character varying, 'terjual'::character varying]::text[]) OR p.id_mahasiswa = (SELECT auth.uid() AS uid))));

CREATE POLICY kategori_baca_pengguna_aktif ON public.kategori AS permissive FOR SELECT TO authenticated
USING ((status::text = 'aktif'::text) AND (SELECT private.akun_aktif() AS akun_aktif));

CREATE POLICY mahasiswa_select_own ON public.mahasiswa AS permissive FOR SELECT TO authenticated
USING (id = (SELECT auth.uid() AS uid));

CREATE POLICY mahasiswa_update_own ON public.mahasiswa AS permissive FOR UPDATE TO authenticated
USING ((id = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif))
WITH CHECK ((id = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif));

CREATE POLICY notifikasi_select_own ON public.notifikasi AS permissive FOR SELECT TO authenticated
USING ((id_mahasiswa = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif));

CREATE POLICY notifikasi_update_own ON public.notifikasi AS permissive FOR UPDATE TO authenticated
USING ((id_mahasiswa = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif))
WITH CHECK ((id_mahasiswa = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif));

CREATE POLICY pengikut_toko_delete_milik_sendiri ON public.pengikut_toko AS permissive FOR DELETE TO authenticated
USING ((id_mahasiswa = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif));

CREATE POLICY pengikut_toko_insert_toko_lain ON public.pengikut_toko AS permissive FOR INSERT TO authenticated
WITH CHECK ((id_mahasiswa = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif) AND EXISTS (SELECT 1 FROM public.toko t WHERE t.id_toko = pengikut_toko.id_toko AND t.id_mahasiswa <> (SELECT auth.uid() AS uid) AND t.status::text = 'aktif'::text));

CREATE POLICY pengikut_toko_select_milik_sendiri ON public.pengikut_toko AS permissive FOR SELECT TO authenticated
USING ((id_mahasiswa = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif));

CREATE POLICY percakapan_insert_buyer ON public.percakapan AS permissive FOR INSERT TO authenticated
WITH CHECK ((id_pembeli = (SELECT auth.uid() AS uid)) AND (id_penjual <> (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif) AND EXISTS (SELECT 1 FROM public.produk p WHERE p.id_produk = percakapan.id_produk AND p.id_mahasiswa = percakapan.id_penjual AND p.status_produk::text = 'tersedia'::text));

CREATE POLICY percakapan_select_participant ON public.percakapan AS permissive FOR SELECT TO authenticated
USING ((SELECT private.akun_aktif() AS akun_aktif) AND (id_pembeli = (SELECT auth.uid() AS uid) OR id_penjual = (SELECT auth.uid() AS uid)));

CREATE POLICY pesan_insert_sender_participant ON public.pesan AS permissive FOR INSERT TO authenticated
WITH CHECK ((id_pengirim = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif) AND EXISTS (SELECT 1 FROM public.percakapan c WHERE c.id_percakapan = pesan.id_percakapan AND (c.id_pembeli = (SELECT auth.uid() AS uid) OR c.id_penjual = (SELECT auth.uid() AS uid))));

CREATE POLICY pesan_select_participant ON public.pesan AS permissive FOR SELECT TO authenticated
USING ((SELECT private.akun_aktif() AS akun_aktif) AND EXISTS (SELECT 1 FROM public.percakapan c WHERE c.id_percakapan = pesan.id_percakapan AND (c.id_pembeli = (SELECT auth.uid() AS uid) OR c.id_penjual = (SELECT auth.uid() AS uid))));

CREATE POLICY pesan_update_baca_atau_hapus ON public.pesan AS permissive FOR UPDATE TO authenticated
USING ((SELECT private.akun_aktif() AS akun_aktif) AND EXISTS (SELECT 1 FROM public.percakapan c WHERE c.id_percakapan = pesan.id_percakapan AND (c.id_pembeli = (SELECT auth.uid() AS uid) OR c.id_penjual = (SELECT auth.uid() AS uid))) AND (id_pengirim <> (SELECT auth.uid() AS uid) OR dihapus_pada IS NULL))
WITH CHECK ((SELECT private.akun_aktif() AS akun_aktif) AND EXISTS (SELECT 1 FROM public.percakapan c WHERE c.id_percakapan = pesan.id_percakapan AND (c.id_pembeli = (SELECT auth.uid() AS uid) OR c.id_penjual = (SELECT auth.uid() AS uid))) AND (id_pengirim <> (SELECT auth.uid() AS uid) OR (dihapus_pada IS NOT NULL AND isi_pesan = 'Pesan telah dihapus'::text)));

CREATE POLICY produk_delete_own ON public.produk AS permissive FOR DELETE TO authenticated
USING ((id_mahasiswa = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif));

CREATE POLICY produk_insert_own ON public.produk AS permissive FOR INSERT TO authenticated
WITH CHECK ((id_mahasiswa = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif));

CREATE POLICY produk_read_catalog_or_own ON public.produk AS permissive FOR SELECT TO authenticated
USING ((SELECT private.akun_aktif() AS akun_aktif) AND (((status_produk::text = ANY (ARRAY['tersedia'::character varying, 'terjual'::character varying]::text[])) AND private.mahasiswa_aktif(id_mahasiswa)) OR id_mahasiswa = (SELECT auth.uid() AS uid)));

CREATE POLICY produk_update_own ON public.produk AS permissive FOR UPDATE TO authenticated
USING ((id_mahasiswa = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif))
WITH CHECK ((id_mahasiswa = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif));

CREATE POLICY profil_pengguna_select_active ON public.profil_pengguna AS permissive FOR SELECT TO authenticated
USING (private.akun_aktif() AND private.mahasiswa_aktif(id_mahasiswa));

CREATE POLICY profil_pengguna_update_own ON public.profil_pengguna AS permissive FOR UPDATE TO authenticated
USING ((id_mahasiswa = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif))
WITH CHECK ((id_mahasiswa = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif) AND (foto_profil_path IS NULL OR foto_profil_path LIKE ((SELECT auth.uid() AS uid)::text || '/profil/%'::text)));

CREATE POLICY riwayat_stok_select_owner ON public.riwayat_stok AS permissive FOR SELECT TO authenticated
USING (id_mahasiswa = (SELECT auth.uid() AS uid));

CREATE POLICY toko_insert_own ON public.toko AS permissive FOR INSERT TO authenticated
WITH CHECK ((id_mahasiswa = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif) AND (foto_toko_path IS NULL OR foto_toko_path LIKE ((SELECT auth.uid() AS uid)::text || '/toko/%'::text)));

CREATE POLICY toko_select_active ON public.toko AS permissive FOR SELECT TO authenticated
USING (private.akun_aktif() AND private.mahasiswa_aktif(id_mahasiswa));

CREATE POLICY toko_update_own ON public.toko AS permissive FOR UPDATE TO authenticated
USING ((id_mahasiswa = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif))
WITH CHECK ((id_mahasiswa = (SELECT auth.uid() AS uid)) AND (SELECT private.akun_aktif() AS akun_aktif) AND (foto_toko_path IS NULL OR foto_toko_path LIKE ((SELECT auth.uid() AS uid)::text || '/toko/%'::text)));

-- ============================================================
-- POLICY STORAGE (memerlukan schema storage bawaan Supabase)
-- ============================================================

CREATE POLICY mavora_public_delete_owner ON storage.objects AS permissive FOR DELETE TO authenticated
USING (bucket_id = 'mavora-public'::text AND private.akun_aktif() AND (storage.foldername(name))[1] = (SELECT auth.uid() AS uid)::text AND (((storage.foldername(name))[2] = ANY (ARRAY['profil'::text, 'toko'::text])) OR ((storage.foldername(name))[2] = 'produk'::text AND EXISTS (SELECT 1 FROM public.produk p WHERE p.id_produk::text = (storage.foldername(objects.name))[3] AND p.id_mahasiswa = (SELECT auth.uid() AS uid)))));

CREATE POLICY mavora_public_update_owner ON storage.objects AS permissive FOR UPDATE TO authenticated
USING (bucket_id = 'mavora-public'::text AND private.akun_aktif() AND (storage.foldername(name))[1] = (SELECT auth.uid() AS uid)::text AND (((storage.foldername(name))[2] = ANY (ARRAY['profil'::text, 'toko'::text])) OR ((storage.foldername(name))[2] = 'produk'::text AND EXISTS (SELECT 1 FROM public.produk p WHERE p.id_produk::text = (storage.foldername(objects.name))[3] AND p.id_mahasiswa = (SELECT auth.uid() AS uid)))))
WITH CHECK (bucket_id = 'mavora-public'::text AND private.akun_aktif() AND (storage.foldername(name))[1] = (SELECT auth.uid() AS uid)::text AND (((storage.foldername(name))[2] = ANY (ARRAY['profil'::text, 'toko'::text])) OR ((storage.foldername(name))[2] = 'produk'::text AND EXISTS (SELECT 1 FROM public.produk p WHERE p.id_produk::text = (storage.foldername(objects.name))[3] AND p.id_mahasiswa = (SELECT auth.uid() AS uid)))));

CREATE POLICY mavora_public_upload_owner ON storage.objects AS permissive FOR INSERT TO authenticated
WITH CHECK (bucket_id = 'mavora-public'::text AND private.akun_aktif() AND (storage.foldername(name))[1] = (SELECT auth.uid() AS uid)::text AND (((storage.foldername(name))[2] = ANY (ARRAY['profil'::text, 'toko'::text])) OR ((storage.foldername(name))[2] = 'produk'::text AND EXISTS (SELECT 1 FROM public.produk p WHERE p.id_produk::text = (storage.foldername(objects.name))[3] AND p.id_mahasiswa = (SELECT auth.uid() AS uid)))));

-- Tabel kata_terlarang sengaja tidak memiliki policy RLS langsung.
-- Tabel hanya dibaca oleh fungsi SECURITY DEFINER yang memeriksa kamus.

-- service_role memiliki hak penuh pada tabel aplikasi sesuai konfigurasi project sumber.
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO service_role;
