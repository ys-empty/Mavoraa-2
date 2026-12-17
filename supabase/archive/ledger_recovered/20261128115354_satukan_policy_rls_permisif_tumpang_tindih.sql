
-- Menyatukan policy permisif yang tumpang tindih tanpa memperluas atau
-- mengurangi hak akses admin, moderator, staf, dan pemilik data.

BEGIN;

-- KATA TERLARANG:
-- Admin tetap dapat mengelola seluruh baris; admin dan staf tetap dapat membaca.
DROP POLICY IF EXISTS kata_terlarang_admin_manage ON public.kata_terlarang;
DROP POLICY IF EXISTS kata_terlarang_staff_read ON public.kata_terlarang;

CREATE POLICY kata_terlarang_admin_insert
ON public.kata_terlarang FOR INSERT TO authenticated
WITH CHECK ((SELECT public.is_admin()));

CREATE POLICY kata_terlarang_admin_update
ON public.kata_terlarang FOR UPDATE TO authenticated
USING ((SELECT public.is_admin()))
WITH CHECK ((SELECT public.is_admin()));

CREATE POLICY kata_terlarang_admin_delete
ON public.kata_terlarang FOR DELETE TO authenticated
USING ((SELECT public.is_admin()));

CREATE POLICY kata_terlarang_baca_admin_dan_staff
ON public.kata_terlarang FOR SELECT TO authenticated
USING ((SELECT public.is_admin()) OR (SELECT public.is_staff()));

-- KATEGORI:
-- Pengguna aktif tetap membaca kategori aktif; admin tetap membaca seluruh
-- kategori dan mengelola data; staf tetap memiliki hak baca.
DROP POLICY IF EXISTS kategori_admin_manage ON public.kategori;
DROP POLICY IF EXISTS kategori_read_active ON public.kategori;

CREATE POLICY kategori_admin_insert
ON public.kategori FOR INSERT TO authenticated
WITH CHECK ((SELECT public.is_admin()));

CREATE POLICY kategori_admin_update
ON public.kategori FOR UPDATE TO authenticated
USING ((SELECT public.is_admin()))
WITH CHECK ((SELECT public.is_admin()));

CREATE POLICY kategori_admin_delete
ON public.kategori FOR DELETE TO authenticated
USING ((SELECT public.is_admin()));

CREATE POLICY kategori_baca_pengguna_dan_staf
ON public.kategori FOR SELECT TO authenticated
USING (
  (
    status = 'aktif'
    AND (SELECT public.akun_aktif())
  )
  OR (SELECT public.is_admin())
  OR (SELECT public.is_staff())
);

-- PERAN PENGGUNA:
-- Admin tetap mengelola seluruh peran; admin dan staf tetap dapat membaca.
DROP POLICY IF EXISTS peran_admin_manage ON public.peran_pengguna;
DROP POLICY IF EXISTS peran_select_staff ON public.peran_pengguna;

CREATE POLICY peran_admin_insert
ON public.peran_pengguna FOR INSERT TO authenticated
WITH CHECK ((SELECT public.is_admin()));

CREATE POLICY peran_admin_update
ON public.peran_pengguna FOR UPDATE TO authenticated
USING ((SELECT public.is_admin()))
WITH CHECK ((SELECT public.is_admin()));

CREATE POLICY peran_admin_delete
ON public.peran_pengguna FOR DELETE TO authenticated
USING ((SELECT public.is_admin()));

CREATE POLICY peran_baca_admin_dan_staff
ON public.peran_pengguna FOR SELECT TO authenticated
USING ((SELECT public.is_admin()) OR (SELECT public.is_staff()));

-- PRODUK:
-- Policy ALL milik staf dipecah per operasi agar tidak tumpang tindih.
-- Perilaku staf dipertahankan untuk INSERT, SELECT, UPDATE, dan DELETE.
-- Pemilik tetap hanya dapat INSERT, SELECT, dan UPDATE produk miliknya.
DROP POLICY IF EXISTS produk_staff_manage ON public.produk;

ALTER POLICY produk_insert_own
ON public.produk
WITH CHECK (
  (
    id_mahasiswa = (SELECT auth.uid())
    AND (SELECT public.akun_aktif())
  )
  OR (SELECT public.is_staff())
);

ALTER POLICY produk_read_catalog_or_own
ON public.produk
USING (
  (SELECT public.is_staff())
  OR (
    (SELECT public.akun_aktif())
    AND (
      (
        status_produk IN ('tersedia', 'terjual')
        AND public.mahasiswa_aktif(id_mahasiswa)
      )
      OR id_mahasiswa = (SELECT auth.uid())
    )
  )
);

ALTER POLICY produk_update_own
ON public.produk
USING (
  (
    id_mahasiswa = (SELECT auth.uid())
    AND (SELECT public.akun_aktif())
  )
  OR (SELECT public.is_staff())
)
WITH CHECK (
  (
    id_mahasiswa = (SELECT auth.uid())
    AND (SELECT public.akun_aktif())
  )
  OR (SELECT public.is_staff())
);

CREATE POLICY produk_hapus_staff
ON public.produk FOR DELETE TO authenticated
USING ((SELECT public.is_staff()));

COMMIT;
;
