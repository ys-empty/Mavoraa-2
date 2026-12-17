
-- Kedua view hanya menjadi antarmuka baca; seluruh pembatasan baris tetap mengikuti RLS tabel sumber.
REVOKE ALL ON TABLE public.view_katalog_produk, public.view_profil_penjual FROM PUBLIC;
REVOKE ALL ON TABLE public.view_katalog_produk, public.view_profil_penjual FROM anon;
REVOKE ALL ON TABLE public.view_katalog_produk, public.view_profil_penjual FROM authenticated;
GRANT SELECT ON TABLE public.view_katalog_produk, public.view_profil_penjual TO authenticated;

COMMENT ON VIEW public.view_katalog_produk IS
  'View baca katalog produk. Menggunakan security_invoker agar hak akses dan RLS tabel sumber tetap berlaku.';
COMMENT ON VIEW public.view_profil_penjual IS
  'View baca profil penjual. Menggunakan security_invoker agar hak akses dan RLS tabel sumber tetap berlaku.';
;
