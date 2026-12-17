
-- Secure the auto-published catalog view and disable obsolete admin approval RPC.
begin;

alter view public.view_katalog_produk
  set (security_invoker = true);

revoke execute on function public.moderasi_produk(uuid, text, text)
  from public, anon, authenticated;

commit;
;
