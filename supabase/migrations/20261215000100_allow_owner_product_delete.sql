-- MAVORA: izinkan akun terautentikasi menjalankan DELETE pada produk.
-- RLS tetap membatasi baris yang dapat dihapus hanya produk milik sendiri.
GRANT DELETE ON TABLE public.produk TO authenticated;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'produk'
      AND policyname = 'produk_delete_own'
  ) THEN
    CREATE POLICY produk_delete_own
      ON public.produk
      FOR DELETE
      TO authenticated
      USING (
        id_mahasiswa = (SELECT auth.uid())
        AND (SELECT private.akun_aktif())
      );
  END IF;
END
$$;
