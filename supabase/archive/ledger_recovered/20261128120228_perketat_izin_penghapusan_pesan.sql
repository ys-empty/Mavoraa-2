
-- Pengguna tidak boleh memperoleh izin langsung untuk mengedit isi pesan.
-- Isi pesan hanya dapat diganti trigger ketika pengirim melakukan soft delete.
REVOKE UPDATE (isi_pesan) ON public.pesan FROM authenticated;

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

    NEW.dihapus_pada := pg_catalog.now();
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

COMMENT ON FUNCTION public.atur_hapus_pesan_sendiri() IS
  'Membatasi soft delete kepada pengirim sendiri; mengisi waktu penghapusan dari basis data dan mengganti isi dengan penanda. Peserta lain hanya dapat menandai pesan sebagai dibaca.';
;
