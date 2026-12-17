
-- =========================================================
-- 1. Semua kata aktif menjadi aturan penolakan, bukan sensor.
-- =========================================================
CREATE OR REPLACE FUNCTION private.tolak_jika_mengandung_kata_terlarang(p_text text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
    v_word text;
    v_pattern text;
BEGIN
    IF p_text IS NULL OR pg_catalog.btrim(p_text) = '' THEN
        RETURN;
    END IF;

    FOR v_word IN
        SELECT lower(pg_catalog.btrim(k.kata))
        FROM public.kata_terlarang AS k
        WHERE k.status = 'aktif'
          AND pg_catalog.btrim(k.kata) <> ''
          AND k.kata ~ '^[[:alnum:] ]+$'
        ORDER BY pg_catalog.char_length(k.kata) DESC
    LOOP
        v_pattern := '(^|[^[:alnum:]_])'
            || pg_catalog.regexp_replace(v_word, '[[:space:]]+', '[[:space:]]+', 'g')
            || '($|[^[:alnum:]_])';

        IF p_text ~* v_pattern THEN
            RAISE EXCEPTION USING
                ERRCODE = '22023',
                MESSAGE = 'Kiriman ditolak karena mengandung kata atau frasa yang dilarang. Hapus bagian tersebut sebelum mengirim ulang.';
        END IF;
    END LOOP;
END;
$function$;

REVOKE ALL ON FUNCTION private.tolak_jika_mengandung_kata_terlarang(text)
FROM PUBLIC, anon, authenticated;

UPDATE public.kata_terlarang
SET tindakan = 'tolak'
WHERE tindakan IS DISTINCT FROM 'tolak';

ALTER TABLE public.kata_terlarang
    ALTER COLUMN tindakan SET DEFAULT 'tolak';

ALTER TABLE public.kata_terlarang
    DROP CONSTRAINT IF EXISTS kata_terlarang_tindakan_check;

ALTER TABLE public.kata_terlarang
    ADD CONSTRAINT kata_terlarang_tindakan_check
    CHECK (tindakan = 'tolak');

COMMENT ON COLUMN public.kata_terlarang.tindakan IS
'Seluruh kata aktif selalu menggunakan tindakan tolak. Kiriman yang mengandung kata ini tidak disimpan.';

CREATE OR REPLACE FUNCTION public.mavora_filter_product_forbidden_words()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
    PERFORM private.tolak_jika_mengandung_kata_terlarang(NEW.nama_produk);
    PERFORM private.tolak_jika_mengandung_kata_terlarang(NEW.deskripsi);

    RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.saring_kata_terlarang_pesan()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
    IF auth.uid() IS NULL OR NOT private.akun_aktif() THEN
        RAISE EXCEPTION 'Sesi mahasiswa aktif diperlukan.';
    END IF;

    PERFORM private.tolak_jika_mengandung_kata_terlarang(NEW.isi_pesan);

    NEW.dihapus_pada := NULL;
    RETURN NEW;
END;
$function$;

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
SET search_path = ''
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
        FROM public.kategori AS k
        WHERE k.id_kategori = p_id_kategori
          AND k.status = 'aktif'
    ) THEN
        RAISE EXCEPTION 'Kategori produk tidak tersedia.';
    END IF;

    v_name := pg_catalog.btrim(coalesce(p_nama_produk, ''));
    v_description := pg_catalog.btrim(coalesce(p_deskripsi, ''));

    PERFORM private.tolak_jika_mengandung_kata_terlarang(v_name);
    PERFORM private.tolak_jika_mengandung_kata_terlarang(v_description);

    IF v_name = '' THEN
        RAISE EXCEPTION 'Nama produk wajib diisi.';
    END IF;

    IF v_description = '' OR pg_catalog.char_length(v_description) > 1000 THEN
        RAISE EXCEPTION 'Deskripsi produk wajib diisi dan maksimal 1.000 karakter.';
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

DROP FUNCTION IF EXISTS public.mavora_strip_forbidden_words(text);

-- =========================================================
-- 2. Mengubah relasi mengikuti mahasiswa -> toko.
-- Tabel lama kosong, jadi tidak ada data follow yang hilang.
-- =========================================================
ALTER TABLE public.pengikut RENAME TO pengikut_toko;
ALTER TABLE public.pengikut_toko RENAME COLUMN id_pengikut TO id_mahasiswa;
ALTER TABLE public.pengikut_toko RENAME COLUMN id_diikuti TO id_toko;

ALTER TABLE public.pengikut_toko
    DROP CONSTRAINT IF EXISTS pengikut_id_pengikut_fkey;
ALTER TABLE public.pengikut_toko
    DROP CONSTRAINT IF EXISTS pengikut_id_diikuti_fkey;

ALTER TABLE public.pengikut_toko
    RENAME CONSTRAINT pengikut_pkey TO pengikut_toko_pkey;

ALTER TABLE public.pengikut_toko
    ADD CONSTRAINT pengikut_toko_id_mahasiswa_fkey
    FOREIGN KEY (id_mahasiswa)
    REFERENCES public.mahasiswa(id)
    ON DELETE CASCADE;

ALTER TABLE public.pengikut_toko
    ADD CONSTRAINT pengikut_toko_id_toko_fkey
    FOREIGN KEY (id_toko)
    REFERENCES public.toko(id_toko)
    ON DELETE CASCADE;

ALTER INDEX public.pengikut_target_idx
    RENAME TO pengikut_toko_id_toko_idx;

ALTER TABLE public.pengikut_toko ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.pengikut_toko FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, DELETE ON TABLE public.pengikut_toko TO authenticated;

CREATE POLICY pengikut_toko_select_milik_sendiri
ON public.pengikut_toko
FOR SELECT
TO authenticated
USING (
    id_mahasiswa = (SELECT auth.uid())
    AND (SELECT private.akun_aktif())
);

CREATE POLICY pengikut_toko_insert_toko_lain
ON public.pengikut_toko
FOR INSERT
TO authenticated
WITH CHECK (
    id_mahasiswa = (SELECT auth.uid())
    AND (SELECT private.akun_aktif())
    AND EXISTS (
        SELECT 1
        FROM public.toko AS t
        WHERE t.id_toko = pengikut_toko.id_toko
          AND t.id_mahasiswa <> (SELECT auth.uid())
          AND t.status = 'aktif'
    )
);

CREATE POLICY pengikut_toko_delete_milik_sendiri
ON public.pengikut_toko
FOR DELETE
TO authenticated
USING (
    id_mahasiswa = (SELECT auth.uid())
    AND (SELECT private.akun_aktif())
);

COMMENT ON TABLE public.pengikut_toko IS
'Mencatat toko yang diikuti mahasiswa. Pengguna hanya dapat mengikuti toko, bukan akun mahasiswa lain.';

COMMENT ON COLUMN public.pengikut_toko.id_mahasiswa IS
'Mahasiswa yang mengikuti toko.';

COMMENT ON COLUMN public.pengikut_toko.id_toko IS
'Toko yang diikuti oleh mahasiswa.';

COMMENT ON COLUMN public.pengikut_toko.dibuat_pada IS
'Waktu mahasiswa mulai mengikuti toko.';

-- Pertahankan nama RPC dan bentuk respons lama untuk kompatibilitas,
-- tetapi hitung pengikut toko dan jumlah toko yang diikuti.
CREATE OR REPLACE FUNCTION public.get_mavora_social_counts()
RETURNS TABLE(jumlah_pengikut bigint, jumlah_mengikuti bigint)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
    SELECT
        CASE
            WHEN auth.uid() IS NOT NULL AND private.akun_aktif() THEN
                (
                    SELECT count(*)
                    FROM public.pengikut_toko AS pt
                    JOIN public.toko AS t ON t.id_toko = pt.id_toko
                    WHERE t.id_mahasiswa = auth.uid()
                )
            ELSE 0
        END::bigint,
        CASE
            WHEN auth.uid() IS NOT NULL AND private.akun_aktif() THEN
                (
                    SELECT count(*)
                    FROM public.pengikut_toko AS pt
                    WHERE pt.id_mahasiswa = auth.uid()
                )
            ELSE 0
        END::bigint;
$function$;

REVOKE ALL ON FUNCTION public.get_mavora_social_counts() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_mavora_social_counts() TO authenticated;

COMMENT ON FUNCTION public.get_mavora_social_counts() IS
'Mengembalikan jumlah pengikut toko milik mahasiswa dan jumlah toko yang diikuti mahasiswa yang sedang masuk.';
;
