-- Koreksi: Mavora tidak memiliki fitur input atau tampilan stok.
-- Karena itu, perubahan status produk tidak boleh mengubah stok atau membuat
-- catatan riwayat_stok. Validasi kategori aktif tetap dipertahankan.

BEGIN;

DROP TRIGGER IF EXISTS trg_produk_validasi_status_stok ON public.produk;
DROP FUNCTION IF EXISTS private.validasi_status_stok_produk();

CREATE OR REPLACE FUNCTION private.validasi_kategori_produk_aktif()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_status_kategori public.kategori.status%TYPE;
BEGIN
    IF TG_OP = 'INSERT'
       OR NEW.id_kategori IS DISTINCT FROM OLD.id_kategori THEN

        SELECT k.status
          INTO v_status_kategori
          FROM public.kategori AS k
         WHERE k.id_kategori = NEW.id_kategori;

        IF NOT FOUND OR v_status_kategori <> 'aktif' THEN
            RAISE EXCEPTION 'Kategori produk tidak tersedia atau tidak aktif.';
        END IF;
    END IF;

    RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION private.validasi_kategori_produk_aktif()
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION private.validasi_kategori_produk_aktif()
TO service_role;

CREATE TRIGGER trg_produk_validasi_kategori_aktif
BEFORE INSERT OR UPDATE OF id_kategori
ON public.produk
FOR EACH ROW
EXECUTE FUNCTION private.validasi_kategori_produk_aktif();

COMMIT;
