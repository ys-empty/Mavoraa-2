
BEGIN;

-- 1. Pendaftaran tidak lagi membaca atau menyimpan prodi.
CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_nim text;
    v_nama text;
    v_email text;
BEGIN
    v_nim := nullif(trim(new.raw_user_meta_data ->> 'nim'), '');
    v_nama := nullif(trim(new.raw_user_meta_data ->> 'nama'), '');
    v_email := lower(coalesce(new.email, ''));

    IF v_nim IS NULL OR v_nama IS NULL THEN
        RAISE EXCEPTION 'Metadata pendaftaran harus berisi NIM dan nama.';
    END IF;

    IF v_nim !~ '^[0-9]{10}$' THEN
        RAISE EXCEPTION 'NIM harus 10 digit.';
    END IF;

    IF v_email <> lower(v_nim || '@student.umrah.ac.id') THEN
        RAISE EXCEPTION 'Email harus menggunakan format NIM@student.umrah.ac.id.';
    END IF;

    INSERT INTO public.mahasiswa (
        id, nim, nama, email, nomor_whatsapp,
        status, email_terverifikasi_pada
    )
    VALUES (
        new.id,
        v_nim,
        v_nama,
        v_email,
        nullif(trim(new.raw_user_meta_data ->> 'nomor_whatsapp'), ''),
        CASE
            WHEN new.email_confirmed_at IS NOT NULL THEN 'aktif'
            ELSE 'menunggu_verifikasi'
        END,
        new.email_confirmed_at
    );

    INSERT INTO public.profil_pengguna (
        id_mahasiswa, nama_tampilan, username
    )
    VALUES (
        new.id, v_nama, '@mhs_' || v_nim
    );

    RETURN new;
END;
$function$;

-- 2. Fungsi pembuatan produk langsung memublikasikan produk.
-- Penyaringan kata terlarang tetap dijalankan melalui fungsi yang dipertahankan.
CREATE OR REPLACE FUNCTION public.mavora_create_product(
    p_id_kategori uuid,
    p_nama_produk text,
    p_deskripsi text,
    p_harga numeric,
    p_stok integer,
    p_kondisi text,
    p_lokasi_cod text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_user uuid := auth.uid();
    v_name text;
    v_description text;
    v_id uuid;
BEGIN
    IF v_user IS NULL OR NOT private.akun_aktif() THEN
        RAISE EXCEPTION 'Sesi mahasiswa aktif diperlukan.';
    END IF;
    IF p_harga IS NULL OR p_harga < 1000 THEN
        RAISE EXCEPTION 'Harga produk minimal Rp1.000.';
    END IF;
    IF p_stok IS NULL OR p_stok <= 0 THEN
        RAISE EXCEPTION 'Stok awal harus lebih dari nol.';
    END IF;
    IF p_kondisi NOT IN ('baru','bekas','bekas_seperti_baru','bekas_kondisi_baik','bekas_mulus','tidak_memiliki_kondisi') THEN
        RAISE EXCEPTION 'Kondisi produk tidak valid.';
    END IF;
    IF p_lokasi_cod NOT IN ('dompak','senggarang','dirumah') THEN
        RAISE EXCEPTION 'Lokasi COD tidak valid.';
    END IF;
    IF NOT EXISTS (
        SELECT 1
        FROM public.kategori k
        WHERE k.id_kategori = p_id_kategori
          AND k.status = 'aktif'
    ) THEN
        RAISE EXCEPTION 'Kategori produk tidak tersedia.';
    END IF;

    v_name := public.mavora_strip_forbidden_words(p_nama_produk);
    v_description := public.mavora_strip_forbidden_words(p_deskripsi);

    IF pg_catalog.btrim(coalesce(v_name, '')) = '' THEN
        RAISE EXCEPTION 'Nama produk kosong setelah kata terlarang dihapus.';
    END IF;
    IF pg_catalog.btrim(coalesce(v_description, '')) = ''
       OR pg_catalog.char_length(v_description) > 1000 THEN
        RAISE EXCEPTION 'Deskripsi produk tidak valid setelah penyaringan kata terlarang.';
    END IF;

    INSERT INTO public.produk (
        id_mahasiswa, id_kategori, nama_produk, deskripsi, harga, stok,
        kondisi, lokasi_cod, status_produk
    )
    VALUES (
        v_user, p_id_kategori, v_name, v_description, p_harga, p_stok,
        p_kondisi, p_lokasi_cod, 'tersedia'
    )
    RETURNING id_produk INTO v_id;

    RETURN v_id;
END;
$function$;

-- 3. Fungsi jumlah tampilan tidak lagi memeriksa status moderasi.
CREATE OR REPLACE FUNCTION public.increment_mavora_product_view(p_id_produk uuid)
RETURNS bigint
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_total bigint;
BEGIN
    IF auth.uid() IS NULL OR NOT private.akun_aktif() THEN
        RAISE EXCEPTION 'Sesi mahasiswa aktif diperlukan.';
    END IF;

    UPDATE public.produk
       SET jumlah_dilihat = jumlah_dilihat + 1
     WHERE id_produk = p_id_produk
       AND id_mahasiswa <> auth.uid()
       AND status_produk = 'tersedia'
    RETURNING jumlah_dilihat INTO v_total;

    RETURN coalesce(v_total, 0);
END;
$function$;

-- 4. Penyesuaian stok tidak lagi bergantung pada status moderator.
CREATE OR REPLACE FUNCTION public.mavora_adjust_product_stock(
    p_id_produk uuid,
    p_perubahan integer,
    p_catatan text DEFAULT NULL
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_user uuid := auth.uid();
    v_owner uuid;
    v_before integer;
    v_after integer;
    v_kind text;
BEGIN
    IF v_user IS NULL OR NOT private.akun_aktif() THEN
        RAISE EXCEPTION 'Sesi mahasiswa aktif diperlukan.';
    END IF;
    IF p_perubahan IS NULL OR p_perubahan = 0 THEN
        RAISE EXCEPTION 'Perubahan stok tidak boleh nol.';
    END IF;
    IF p_catatan IS NOT NULL AND char_length(p_catatan) > 500 THEN
        RAISE EXCEPTION 'Catatan maksimal 500 karakter.';
    END IF;

    SELECT p.id_mahasiswa, p.stok
      INTO v_owner, v_before
      FROM public.produk p
     WHERE p.id_produk = p_id_produk
     FOR UPDATE;

    IF NOT FOUND OR v_owner <> v_user THEN
        RAISE EXCEPTION 'Produk tidak ditemukan atau bukan milikmu.';
    END IF;

    v_after := v_before + p_perubahan;
    IF v_after < 0 THEN
        RAISE EXCEPTION 'Stok tidak boleh kurang dari nol.';
    END IF;

    UPDATE public.produk
       SET stok = v_after,
           status_produk = CASE
               WHEN v_after = 0 THEN 'terjual'
               WHEN v_before = 0 AND v_after > 0 AND status_produk = 'terjual'
                   THEN 'tersedia'
               ELSE status_produk
           END,
           diperbarui_pada = pg_catalog.now()
     WHERE id_produk = p_id_produk;

    v_kind := CASE WHEN p_perubahan > 0 THEN 'penambahan' ELSE 'penyesuaian' END;

    INSERT INTO public.riwayat_stok (
        id_produk, id_mahasiswa, jenis_perubahan, jumlah_perubahan,
        stok_sebelum, stok_sesudah, catatan
    )
    VALUES (
        p_id_produk, v_user, v_kind, p_perubahan,
        v_before, v_after, nullif(pg_catalog.btrim(coalesce(p_catatan, '')), '')
    );

    RETURN v_after;
END;
$function$;

-- 5. Lepas trigger lama yang hanya menangani kolom moderasi.
DROP TRIGGER IF EXISTS trg_produk_auto_publish ON public.produk;
DROP FUNCTION IF EXISTS public.force_product_auto_publish();

-- 6. Ganti policy yang sebelumnya memberikan akses khusus admin/staf.
DROP POLICY IF EXISTS gambar_produk_read_visible ON public.gambar_produk;
CREATE POLICY gambar_produk_read_visible
ON public.gambar_produk
FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1
        FROM public.produk p
        WHERE p.id_produk = gambar_produk.id_produk
          AND (
              p.status_produk IN ('tersedia', 'terjual')
              OR p.id_mahasiswa = (SELECT auth.uid())
          )
    )
);

DROP POLICY IF EXISTS kategori_admin_delete ON public.kategori;
DROP POLICY IF EXISTS kategori_admin_insert ON public.kategori;
DROP POLICY IF EXISTS kategori_admin_update ON public.kategori;
DROP POLICY IF EXISTS kategori_baca_pengguna_dan_staf ON public.kategori;
CREATE POLICY kategori_baca_pengguna_aktif
ON public.kategori
FOR SELECT TO authenticated
USING (status = 'aktif' AND (SELECT private.akun_aktif()));
REVOKE INSERT, UPDATE, DELETE ON TABLE public.kategori FROM authenticated;

-- Kata terlarang tetap ada. Pengguna aplikasi tidak mengelola kamus secara langsung;
-- fungsi penyaring SECURITY DEFINER tetap membaca tabel ini.
DROP POLICY IF EXISTS kata_terlarang_admin_delete ON public.kata_terlarang;
DROP POLICY IF EXISTS kata_terlarang_admin_insert ON public.kata_terlarang;
DROP POLICY IF EXISTS kata_terlarang_admin_update ON public.kata_terlarang;
DROP POLICY IF EXISTS kata_terlarang_baca_admin_dan_staff ON public.kata_terlarang;
REVOKE ALL PRIVILEGES ON TABLE public.kata_terlarang FROM anon, authenticated;

DROP POLICY IF EXISTS mahasiswa_select_own_or_staff ON public.mahasiswa;
CREATE POLICY mahasiswa_select_own
ON public.mahasiswa
FOR SELECT TO authenticated
USING (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS percakapan_insert_buyer ON public.percakapan;
CREATE POLICY percakapan_insert_buyer
ON public.percakapan
FOR INSERT TO authenticated
WITH CHECK (
    id_pembeli = (SELECT auth.uid())
    AND id_penjual <> (SELECT auth.uid())
    AND (SELECT private.akun_aktif())
    AND EXISTS (
        SELECT 1
        FROM public.produk p
        WHERE p.id_produk = percakapan.id_produk
          AND p.id_mahasiswa = percakapan.id_penjual
          AND p.status_produk = 'tersedia'
    )
);

DROP POLICY IF EXISTS produk_hapus_staff ON public.produk;
DROP POLICY IF EXISTS produk_insert_own ON public.produk;
CREATE POLICY produk_insert_own
ON public.produk
FOR INSERT TO authenticated
WITH CHECK (
    id_mahasiswa = (SELECT auth.uid())
    AND (SELECT private.akun_aktif())
);

DROP POLICY IF EXISTS produk_read_catalog_or_own ON public.produk;
CREATE POLICY produk_read_catalog_or_own
ON public.produk
FOR SELECT TO authenticated
USING (
    (SELECT private.akun_aktif())
    AND (
        (
            status_produk IN ('tersedia', 'terjual')
            AND private.mahasiswa_aktif(id_mahasiswa)
        )
        OR id_mahasiswa = (SELECT auth.uid())
    )
);

DROP POLICY IF EXISTS produk_update_own ON public.produk;
CREATE POLICY produk_update_own
ON public.produk
FOR UPDATE TO authenticated
USING (
    id_mahasiswa = (SELECT auth.uid())
    AND (SELECT private.akun_aktif())
)
WITH CHECK (
    id_mahasiswa = (SELECT auth.uid())
    AND (SELECT private.akun_aktif())
);

DROP POLICY IF EXISTS produk_delete_own ON public.produk;
CREATE POLICY produk_delete_own
ON public.produk
FOR DELETE TO authenticated
USING (
    id_mahasiswa = (SELECT auth.uid())
    AND (SELECT private.akun_aktif())
);

DROP POLICY IF EXISTS profil_pengguna_select_active ON public.profil_pengguna;
CREATE POLICY profil_pengguna_select_active
ON public.profil_pengguna
FOR SELECT TO authenticated
USING (private.akun_aktif() AND private.mahasiswa_aktif(id_mahasiswa));

DROP POLICY IF EXISTS riwayat_stok_select_owner_or_staff ON public.riwayat_stok;
CREATE POLICY riwayat_stok_select_owner
ON public.riwayat_stok
FOR SELECT TO authenticated
USING (id_mahasiswa = (SELECT auth.uid()));

DROP POLICY IF EXISTS toko_select_active ON public.toko;
CREATE POLICY toko_select_active
ON public.toko
FOR SELECT TO authenticated
USING (private.akun_aktif() AND private.mahasiswa_aktif(id_mahasiswa));

-- 7. Hapus pemicu laporan sebelum fungsi pemicunya.
DROP TRIGGER IF EXISTS trg_notify_mavora_report_status ON public.laporan_produk;
DROP FUNCTION IF EXISTS public.mavora_set_report_status(uuid, text);
DROP FUNCTION IF EXISTS public.notify_mavora_report_status();

-- Hapus nilai notifikasi khusus moderasi/laporan; pertahankan jenis lain.
ALTER TABLE public.notifikasi
    DROP CONSTRAINT IF EXISTS notifikasi_jenis_check;
ALTER TABLE public.notifikasi
    ADD CONSTRAINT notifikasi_jenis_check
    CHECK (jenis IN ('pesan_baru', 'pesanan_baru', 'status_pesanan', 'sistem'));

-- 8. Hapus tabel admin/laporan dan kolom lama.
DROP TABLE IF EXISTS public.laporan_produk;
DROP TABLE IF EXISTS public.peran_pengguna;

ALTER TABLE public.mahasiswa
    DROP COLUMN IF EXISTS prodi;

ALTER TABLE public.produk
    DROP COLUMN IF EXISTS status_moderasi,
    DROP COLUMN IF EXISTS catatan_moderasi,
    DROP COLUMN IF EXISTS id_moderator,
    DROP COLUMN IF EXISTS ditinjau_pada;

-- 9. Helper otorisasi khusus admin/staf tidak diperlukan lagi.
DROP FUNCTION IF EXISTS private.is_admin();
DROP FUNCTION IF EXISTS private.is_staff();

COMMIT;
;
