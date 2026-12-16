BEGIN;

ALTER TABLE public.percakapan
  ADD COLUMN IF NOT EXISTS nama_produk_snapshot text,
  ADD COLUMN IF NOT EXISTS harga_produk_snapshot numeric,
  ADD COLUMN IF NOT EXISTS foto_produk_snapshot_path text,
  ADD COLUMN IF NOT EXISTS produk_dihapus_pada timestamptz;

COMMENT ON COLUMN public.percakapan.nama_produk_snapshot IS
'Salinan nama produk untuk menjaga konteks percakapan setelah produk dihapus.';
COMMENT ON COLUMN public.percakapan.harga_produk_snapshot IS
'Salinan harga produk untuk menjaga konteks percakapan setelah produk dihapus.';
COMMENT ON COLUMN public.percakapan.foto_produk_snapshot_path IS
'Jalur foto utama produk yang disimpan sebagai snapshot ketika produk dihapus.';
COMMENT ON COLUMN public.percakapan.produk_dihapus_pada IS
'Waktu produk terkait percakapan dihapus; ID produk menjadi NULL tetapi pesan tetap dipertahankan.';

CREATE OR REPLACE FUNCTION private.simpan_snapshot_produk_sebelum_hapus()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_foto_utama text;
BEGIN
    SELECT gp.storage_path
      INTO v_foto_utama
      FROM public.gambar_produk AS gp
     WHERE gp.id_produk = OLD.id_produk
     ORDER BY gp.urutan
     LIMIT 1;

    UPDATE public.percakapan
       SET nama_produk_snapshot = OLD.nama_produk,
           harga_produk_snapshot = OLD.harga,
           foto_produk_snapshot_path = v_foto_utama,
           produk_dihapus_pada = pg_catalog.clock_timestamp()
     WHERE id_produk = OLD.id_produk;

    RETURN OLD;
END;
$function$;

REVOKE ALL ON FUNCTION private.simpan_snapshot_produk_sebelum_hapus()
FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.simpan_snapshot_produk_sebelum_hapus()
TO service_role;

DROP TRIGGER IF EXISTS trg_simpan_snapshot_produk_sebelum_hapus ON public.produk;
CREATE TRIGGER trg_simpan_snapshot_produk_sebelum_hapus
BEFORE DELETE ON public.produk
FOR EACH ROW
EXECUTE FUNCTION private.simpan_snapshot_produk_sebelum_hapus();

ALTER TABLE public.percakapan
  ALTER COLUMN id_produk DROP NOT NULL;

ALTER TABLE public.percakapan
  DROP CONSTRAINT percakapan_id_produk_fkey;

ALTER TABLE public.percakapan
  ADD CONSTRAINT percakapan_id_produk_fkey
  FOREIGN KEY (id_produk)
  REFERENCES public.produk(id_produk)
  ON DELETE SET NULL;

ALTER TABLE public.percakapan
  ADD CONSTRAINT percakapan_produk_snapshot_check
  CHECK (id_produk IS NOT NULL OR produk_dihapus_pada IS NOT NULL);

-- Penghapusan produk nonaktif menyimpan snapshot percakapan melalui trigger.
DELETE FROM public.produk
WHERE status_produk = 'nonaktif';

ALTER TABLE public.produk
  DROP CONSTRAINT cek_status_produk;

ALTER TABLE public.produk
  ADD CONSTRAINT cek_status_produk
  CHECK (status_produk IN ('tersedia', 'terjual'));

DO $verify$
DECLARE
    v_produk_status_tidak_valid integer;
    v_percakapan_snapshot_tidak_lengkap integer;
BEGIN
    -- Jangan mengikat migration pada jumlah produk/pesan tertentu.
    -- Migration harus dapat dijalankan pada database kosong maupun berisi data berbeda.
    SELECT count(*) INTO v_produk_status_tidak_valid
      FROM public.produk
     WHERE status_produk NOT IN ('tersedia', 'terjual');

    -- Percakapan tanpa relasi produk wajib memiliki snapshot konteks produk.
    -- Foto boleh NULL bila produk memang tidak memiliki gambar.
    SELECT count(*) INTO v_percakapan_snapshot_tidak_lengkap
      FROM public.percakapan
     WHERE id_produk IS NULL
       AND (nama_produk_snapshot IS NULL
            OR harga_produk_snapshot IS NULL
            OR produk_dihapus_pada IS NULL);

    IF v_produk_status_tidak_valid <> 0
       OR v_percakapan_snapshot_tidak_lengkap <> 0 THEN
        RAISE EXCEPTION
          'Verifikasi penghapusan produk gagal. status produk tidak valid=%, snapshot percakapan tidak lengkap=%',
          v_produk_status_tidak_valid, v_percakapan_snapshot_tidak_lengkap;
    END IF;
END;
$verify$;

COMMIT;
