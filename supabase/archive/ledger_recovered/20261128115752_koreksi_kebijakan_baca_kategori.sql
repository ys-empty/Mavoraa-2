
ALTER POLICY kategori_baca_pengguna_dan_staf
ON public.kategori
USING (
  (
    status = 'aktif'
    AND (SELECT public.akun_aktif())
  )
  OR (SELECT public.is_admin())
);
;
