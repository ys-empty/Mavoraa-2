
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

  IF pg_catalog.btrim(coalesce(NEW.isi_pesan, '')) = '' THEN
    RAISE EXCEPTION 'Pesan kosong setelah kata terlarang dihapus. Ubah isi pesan sebelum mengirim.';
  END IF;

  NEW.dihapus_pada := NULL;
  RETURN NEW;
END;
$fungsi$;

COMMENT ON FUNCTION public.saring_kata_terlarang_pesan() IS
  'Menyaring kata terlarang dari pesan baru sebelum disimpan dan menolak pesan yang menjadi kosong setelah penyaringan.';
;
