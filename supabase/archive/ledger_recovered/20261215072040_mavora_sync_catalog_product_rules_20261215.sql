
-- Sinkronisasi database Mavora 15 Desember 2026.
-- Validasi kategori, konsistensi stok/status, ID toko pada katalog,
-- indeks foreign key, dan pembersihan RPC yang tidak dipakai aplikasi.

CREATE OR REPLACE FUNCTION private.validasi_status_stok_produk()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_status_kategori public.kategori.status%TYPE;
    v_actor uuid;
BEGIN
    -- Kategori hanya boleh dipakai ketika masih aktif.
    IF TG_OP = 'INSERT' OR NEW.id_kategori IS DISTINCT FROM OLD.id_kategori THEN
        SELECT k.status
          INTO v_status_kategori
          FROM public.kategori AS k
         WHERE k.id_kategori = NEW.id_kategori;

        IF NOT FOUND OR v_status_kategori <> 'aktif' THEN
            RAISE EXCEPTION 'Kategori produk tidak tersedia atau tidak aktif.';
        END IF;
    END IF;

    -- Produk baru harus dimulai dengan stok positif dan status tersedia.
    IF TG_OP = 'INSERT' THEN
        IF NEW.stok <= 0 THEN
            RAISE EXCEPTION 'Stok awal produk harus lebih dari nol.';
        END IF;

        IF NEW.status_produk <> 'tersedia' THEN
            RAISE EXCEPTION 'Produk baru harus memiliki status tersedia.';
        END IF;

        RETURN NEW;
    END IF;

    -- Produk tersedia tidak boleh memiliki stok kosong.
    IF NEW.status_produk = 'tersedia' AND NEW.stok <= 0 THEN
        RAISE EXCEPTION 'Produk tidak dapat tersedia ketika stok kosong.';
    END IF;

    -- Menandai produk terjual otomatis mengosongkan stok.
    -- Perubahan langsung dari Flutter dicatat oleh trigger.
    -- RPC penyesuaian stok mengatur penulisan riwayatnya sendiri.
    IF NEW.status_produk = 'terjual'
       AND OLD.status_produk IS DISTINCT FROM 'terjual'
       AND OLD.stok > 0 THEN

        v_actor := auth.uid();

        IF v_actor IS NOT NULL AND v_actor IS DISTINCT FROM OLD.id_mahasiswa THEN
            RAISE EXCEPTION 'Pengguna hanya dapat mengubah status produk miliknya.';
        END IF;

        IF pg_catalog.current_setting('mavora.skip_stock_history_trigger', true) IS DISTINCT FROM 'on' THEN
            INSERT INTO public.riwayat_stok (
                id_produk,
                id_mahasiswa,
                jenis_perubahan,
                jumlah_perubahan,
                stok_sebelum,
                stok_sesudah,
                catatan
            )
            VALUES (
                OLD.id_produk,
                OLD.id_mahasiswa,
                'penyesuaian',
                -OLD.stok,
                OLD.stok,
                0,
                'Produk ditandai terjual.'
            );
        END IF;

        NEW.stok := 0;

    ELSIF NEW.status_produk = 'terjual' AND NEW.stok > 0 THEN
        RAISE EXCEPTION 'Produk terjual harus memiliki stok nol.';
    END IF;

    RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION private.validasi_status_stok_produk() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.validasi_status_stok_produk() TO service_role;

DROP TRIGGER IF EXISTS trg_produk_validasi_status_stok ON public.produk;
CREATE TRIGGER trg_produk_validasi_status_stok
BEFORE INSERT OR UPDATE OF id_kategori, stok, status_produk
ON public.produk
FOR EACH ROW
EXECUTE FUNCTION private.validasi_status_stok_produk();

COMMENT ON FUNCTION private.validasi_status_stok_produk() IS
'Menegakkan kategori aktif, stok awal positif, dan konsistensi status tersedia/terjual. Perubahan menjadi terjual mengosongkan stok dan mencatat riwayat.';

CREATE INDEX IF NOT EXISTS produk_id_kategori_idx
    ON public.produk USING btree (id_kategori);

COMMENT ON INDEX public.produk_id_kategori_idx IS
'Indeks pendukung foreign key produk.id_kategori ke kategori.id_kategori.';

CREATE OR REPLACE VIEW public.view_katalog_produk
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

GRANT SELECT (id_toko) ON TABLE public.view_katalog_produk TO authenticated;

-- Pastikan RPC stok yang dipertahankan tidak menulis riwayat dua kali.
CREATE OR REPLACE FUNCTION public.mavora_adjust_product_stock(
    p_id_produk uuid,
    p_perubahan integer,
    p_catatan text DEFAULT NULL::text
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
      FROM public.produk AS p
     WHERE p.id_produk = p_id_produk
     FOR UPDATE;

    IF NOT FOUND OR v_owner <> v_user THEN
        RAISE EXCEPTION 'Produk tidak ditemukan atau bukan milikmu.';
    END IF;

    v_after := v_before + p_perubahan;

    IF v_after < 0 THEN
        RAISE EXCEPTION 'Stok tidak boleh kurang dari nol.';
    END IF;

    v_kind := CASE WHEN p_perubahan > 0 THEN 'penambahan' ELSE 'penyesuaian' END;

    PERFORM pg_catalog.set_config('mavora.skip_stock_history_trigger', 'on', true);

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

    PERFORM pg_catalog.set_config('mavora.skip_stock_history_trigger', 'off', true);

    INSERT INTO public.riwayat_stok (
        id_produk,
        id_mahasiswa,
        jenis_perubahan,
        jumlah_perubahan,
        stok_sebelum,
        stok_sesudah,
        catatan
    )
    VALUES (
        p_id_produk,
        v_user,
        v_kind,
        p_perubahan,
        v_before,
        v_after,
        nullif(pg_catalog.btrim(coalesce(p_catatan, '')), '')
    );

    RETURN v_after;
END;
$function$;

-- RPC lama yang tidak ditemukan pada jalur aplikasi aktif.
DROP FUNCTION IF EXISTS public.arsipkan_produk_milik_sendiri(uuid);
DROP FUNCTION IF EXISTS public.mavora_create_product(uuid, text, text, numeric, integer, text, text);
DROP FUNCTION IF EXISTS public.mavora_set_product_status(uuid, text);
DROP FUNCTION IF EXISTS public.mavora_update_product_details(uuid, uuid, text, text, numeric, text, text);
;
