
-- Fondasi fitur baru Mavora:
-- 1. Panduan pengguna pertama kali.
-- 2. Harga produk minimum Rp1.000.
-- 3. Pencarian nama toko.
-- 4. Pengarsipan produk oleh pemilik tanpa memutus riwayat.
-- 5. Penyaringan kata terlarang otomatis pada pesan.
-- 6. Penghapusan pesan secara lunak oleh pengirim sendiri.

BEGIN;

-- PANDUAN PENGGUNA
ALTER TABLE public.profil_pengguna
  ADD COLUMN IF NOT EXISTS panduan_selesai boolean NOT NULL DEFAULT false;

COMMENT ON COLUMN public.profil_pengguna.panduan_selesai IS
  'Penanda bahwa mahasiswa sudah menyelesaikan panduan pengguna saat pertama kali masuk aplikasi.';

GRANT UPDATE (panduan_selesai)
  ON public.profil_pengguna TO authenticated;

-- HARGA PRODUK MINIMUM RP1.000
ALTER TABLE public.produk
  DROP CONSTRAINT IF EXISTS produk_harga_check;

ALTER TABLE public.produk
  ADD CONSTRAINT cek_harga_produk_minimum
  CHECK (harga >= 1000);

COMMENT ON CONSTRAINT cek_harga_produk_minimum ON public.produk IS
  'Memastikan harga produk minimal Rp1.000.';

-- PENCARIAN NAMA TOKO (pencarian awalan tanpa membedakan huruf besar/kecil)
CREATE INDEX IF NOT EXISTS indeks_toko_nama_toko_pencarian
  ON public.toko (lower(nama_toko) text_pattern_ops);

COMMENT ON INDEX public.indeks_toko_nama_toko_pencarian IS
  'Indeks untuk mempercepat pencarian nama toko berdasarkan awalan tanpa membedakan huruf besar dan kecil.';

-- ARSIP PRODUK PEMILIK
-- Produk tidak dihapus permanen agar relasi percakapan, favorit, dan transaksi
-- tetap utuh. Status nonaktif membuat produk tidak ditampilkan di katalog.
CREATE OR REPLACE FUNCTION public.arsipkan_produk_milik_sendiri(p_id_produk uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path TO ''
AS $fungsi$
DECLARE
  v_jumlah integer;
BEGIN
  IF auth.uid() IS NULL OR NOT public.akun_aktif() THEN
    RAISE EXCEPTION 'Sesi mahasiswa aktif diperlukan.';
  END IF;

  UPDATE public.produk
     SET status_produk = 'nonaktif',
         diperbarui_pada = pg_catalog.now()
   WHERE id_produk = p_id_produk
     AND id_mahasiswa = auth.uid();

  GET DIAGNOSTICS v_jumlah = ROW_COUNT;
  RETURN v_jumlah = 1;
END;
$fungsi$;

REVOKE ALL ON FUNCTION public.arsipkan_produk_milik_sendiri(uuid)
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.arsipkan_produk_milik_sendiri(uuid)
  TO authenticated;

COMMENT ON FUNCTION public.arsipkan_produk_milik_sendiri(uuid) IS
  'Mengarsipkan produk milik mahasiswa dengan mengubah status menjadi nonaktif. Baris produk tidak dihapus agar riwayat pesanan dan percakapan tetap utuh.';

-- KATA TERLARANG PADA CHAT
ALTER TABLE public.pesan
  ADD COLUMN IF NOT EXISTS dihapus_pada timestamptz;

COMMENT ON COLUMN public.pesan.dihapus_pada IS
  'Waktu pesan dihapus secara lunak oleh pengirim. NULL berarti pesan belum dihapus.';

CREATE OR REPLACE FUNCTION public.saring_kata_terlarang_pesan()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $fungsi$
BEGIN
  IF auth.uid() IS NULL OR NOT public.akun_aktif() THEN
    RAISE EXCEPTION 'Sesi mahasiswa aktif diperlukan.';
  END IF;

  NEW.isi_pesan := public.mavora_strip_forbidden_words(NEW.isi_pesan);

  IF pg_catalog.btrim(pg_catalog.coalesce(NEW.isi_pesan, '')) = '' THEN
    RAISE EXCEPTION 'Pesan kosong setelah kata terlarang dihapus. Ubah isi pesan sebelum mengirim.';
  END IF;

  NEW.dihapus_pada := NULL;
  RETURN NEW;
END;
$fungsi$;

REVOKE ALL ON FUNCTION public.saring_kata_terlarang_pesan()
  FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_pesan_saring_kata_terlarang ON public.pesan;
CREATE TRIGGER trg_pesan_saring_kata_terlarang
BEFORE INSERT ON public.pesan
FOR EACH ROW
EXECUTE FUNCTION public.saring_kata_terlarang_pesan();

COMMENT ON FUNCTION public.saring_kata_terlarang_pesan() IS
  'Menyaring kata terlarang dari pesan baru sebelum disimpan dan menolak pesan yang menjadi kosong setelah penyaringan.';

COMMENT ON TRIGGER trg_pesan_saring_kata_terlarang ON public.pesan IS
  'Menjalankan penyaringan kata terlarang pada isi pesan sebelum pesan disimpan.';

-- ATUR PENGHAPUSAN PESAN OLEH PENGIRIM
-- Peserta lain hanya boleh mengubah penanda dibaca. Pengirim hanya boleh
-- melakukan transisi satu kali ke kondisi terhapus.
CREATE OR REPLACE FUNCTION public.atur_hapus_pesan_sendiri()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO ''
AS $fungsi$
BEGIN
  IF auth.uid() IS NULL OR NOT public.akun_aktif() THEN
    RAISE EXCEPTION 'Sesi mahasiswa aktif diperlukan.';
  END IF;

  IF auth.uid() = OLD.id_pengirim THEN
    IF OLD.dihapus_pada IS NOT NULL THEN
      RAISE EXCEPTION 'Pesan sudah dihapus.';
    END IF;

    IF NEW.dihapus_pada IS NULL THEN
      RAISE EXCEPTION 'Pengirim hanya dapat mengubah pesan melalui penghapusan.';
    END IF;

    NEW.isi_pesan := 'Pesan telah dihapus';
  ELSE
    IF NEW.isi_pesan IS DISTINCT FROM OLD.isi_pesan
       OR NEW.dihapus_pada IS DISTINCT FROM OLD.dihapus_pada THEN
      RAISE EXCEPTION 'Peserta lain hanya dapat menandai pesan sebagai dibaca.';
    END IF;
  END IF;

  RETURN NEW;
END;
$fungsi$;

REVOKE ALL ON FUNCTION public.atur_hapus_pesan_sendiri()
  FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_pesan_validasi_hapus_sendiri ON public.pesan;
CREATE TRIGGER trg_pesan_validasi_hapus_sendiri
BEFORE UPDATE OF isi_pesan, dihapus_pada ON public.pesan
FOR EACH ROW
EXECUTE FUNCTION public.atur_hapus_pesan_sendiri();

COMMENT ON FUNCTION public.atur_hapus_pesan_sendiri() IS
  'Membatasi penghapusan pesan kepada pengirim sendiri, mengganti isi pesan dengan penanda, dan mencegah peserta lain mengubah isi atau status penghapusan pesan.';

COMMENT ON TRIGGER trg_pesan_validasi_hapus_sendiri ON public.pesan IS
  'Memastikan hanya pengirim yang dapat menghapus pesan miliknya dan menjaga isi pesan peserta lain tetap utuh.';

-- Gabungkan akses UPDATE pesan: penerima dapat memperbarui waktu dibaca;
-- pengirim hanya dapat menghapus pesan sendiri yang belum dihapus.
DROP POLICY IF EXISTS pesan_update_read_participant ON public.pesan;

CREATE POLICY pesan_update_baca_atau_hapus
ON public.pesan FOR UPDATE TO authenticated
USING (
  (SELECT public.akun_aktif())
  AND EXISTS (
    SELECT 1
    FROM public.percakapan c
    WHERE c.id_percakapan = pesan.id_percakapan
      AND (
        c.id_pembeli = (SELECT auth.uid())
        OR c.id_penjual = (SELECT auth.uid())
      )
  )
  AND (
    id_pengirim <> (SELECT auth.uid())
    OR dihapus_pada IS NULL
  )
)
WITH CHECK (
  (SELECT public.akun_aktif())
  AND EXISTS (
    SELECT 1
    FROM public.percakapan c
    WHERE c.id_percakapan = pesan.id_percakapan
      AND (
        c.id_pembeli = (SELECT auth.uid())
        OR c.id_penjual = (SELECT auth.uid())
      )
  )
  AND (
    id_pengirim <> (SELECT auth.uid())
    OR (
      dihapus_pada IS NOT NULL
      AND isi_pesan = 'Pesan telah dihapus'
    )
  )
);

COMMENT ON POLICY pesan_update_baca_atau_hapus ON public.pesan IS
  'Penerima hanya dapat memperbarui waktu dibaca; pengirim hanya dapat menghapus pesan miliknya sendiri satu kali.';

GRANT UPDATE (isi_pesan, dihapus_pada)
  ON public.pesan TO authenticated;

-- Perbarui ringkasan percakapan dan notifikasi setelah pesan dihapus.
-- SECURITY DEFINER digunakan hanya untuk memperbarui ringkasan dan notifikasi
-- terkait; fungsi tidak diekspos sebagai RPC publik.
CREATE OR REPLACE FUNCTION public.perbarui_ringkasan_percakapan_setelah_pesan_dihapus()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $fungsi$
DECLARE
  v_pesan_terakhir text;
  v_waktu_terakhir timestamptz;
BEGIN
  IF OLD.dihapus_pada IS NULL AND NEW.dihapus_pada IS NOT NULL THEN
    SELECT m.isi_pesan, m.dibuat_pada
      INTO v_pesan_terakhir, v_waktu_terakhir
      FROM public.pesan m
     WHERE m.id_percakapan = NEW.id_percakapan
       AND m.dihapus_pada IS NULL
     ORDER BY m.dibuat_pada DESC, m.id_pesan DESC
     LIMIT 1;

    UPDATE public.percakapan
       SET pesan_terakhir = COALESCE(v_pesan_terakhir, 'Pesan telah dihapus'),
           pesan_terakhir_pada = COALESCE(v_waktu_terakhir, NEW.dibuat_pada),
           diperbarui_pada = pg_catalog.now()
     WHERE id_percakapan = NEW.id_percakapan;

    UPDATE public.notifikasi
       SET isi = 'Pesan telah dihapus'
     WHERE jenis = 'pesan_baru'
       AND data->>'id_pesan' = NEW.id_pesan::text;
  END IF;

  RETURN NEW;
END;
$fungsi$;

REVOKE ALL ON FUNCTION public.perbarui_ringkasan_percakapan_setelah_pesan_dihapus()
  FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_pesan_perbarui_ringkasan_setelah_hapus ON public.pesan;
CREATE TRIGGER trg_pesan_perbarui_ringkasan_setelah_hapus
AFTER UPDATE OF dihapus_pada ON public.pesan
FOR EACH ROW
EXECUTE FUNCTION public.perbarui_ringkasan_percakapan_setelah_pesan_dihapus();

COMMENT ON FUNCTION public.perbarui_ringkasan_percakapan_setelah_pesan_dihapus() IS
  'Memperbarui ringkasan percakapan dan mengganti isi notifikasi terkait setelah pesan dihapus secara lunak.';

COMMENT ON TRIGGER trg_pesan_perbarui_ringkasan_setelah_hapus ON public.pesan IS
  'Menjaga ringkasan percakapan dan notifikasi tetap sesuai setelah pesan dihapus.';

COMMIT;
;
