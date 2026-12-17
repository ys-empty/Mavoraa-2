CREATE OR REPLACE FUNCTION private.ubah_status_produk(
    p_id_produk uuid,
    p_status_baru text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
    v_id_mahasiswa uuid;
    v_status_lama text;
BEGIN
    IF auth.uid() IS NULL OR NOT private.akun_aktif() THEN
        RAISE EXCEPTION 'Akun tidak aktif atau belum terautentikasi'
            USING ERRCODE = '42501';
    END IF;

    IF p_status_baru IS NULL
       OR p_status_baru NOT IN ('tersedia', 'terjual') THEN
        RAISE EXCEPTION 'Status produk tidak valid'
            USING ERRCODE = '22023';
    END IF;

    SELECT p.id_mahasiswa, p.status_produk::text
      INTO v_id_mahasiswa, v_status_lama
      FROM public.produk AS p
     WHERE p.id_produk = p_id_produk
     FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Produk tidak ditemukan'
            USING ERRCODE = 'P0002';
    END IF;

    IF v_id_mahasiswa IS DISTINCT FROM auth.uid() THEN
        RAISE EXCEPTION 'Tidak memiliki akses untuk mengubah produk ini'
            USING ERRCODE = '42501';
    END IF;

    IF v_status_lama IS DISTINCT FROM p_status_baru THEN
        UPDATE public.produk
           SET status_produk = p_status_baru
         WHERE id_produk = p_id_produk
           AND id_mahasiswa = auth.uid();
    END IF;
END;
$function$;

CREATE OR REPLACE FUNCTION public.mavora_ubah_status_produk(
    p_id_produk uuid,
    p_status_baru text
)
RETURNS void
LANGUAGE sql
SECURITY INVOKER
SET search_path = ''
AS $function$
    SELECT private.ubah_status_produk(p_id_produk, p_status_baru);
$function$;

REVOKE ALL ON FUNCTION private.ubah_status_produk(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.ubah_status_produk(uuid, text) TO authenticated;

REVOKE ALL ON FUNCTION public.mavora_ubah_status_produk(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mavora_ubah_status_produk(uuid, text) TO authenticated;

REVOKE UPDATE (status_produk) ON TABLE public.produk FROM authenticated;
