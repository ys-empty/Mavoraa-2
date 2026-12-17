
DROP FUNCTION IF EXISTS public.mavora_is_following(uuid);
DROP FUNCTION IF EXISTS public.mavora_set_follow(uuid, boolean);

DROP TRIGGER IF EXISTS trg_notify_mavora_product_moderation ON public.produk;
DROP FUNCTION IF EXISTS public.notify_mavora_product_moderation();
DROP FUNCTION IF EXISTS public.moderasi_produk(uuid, text, text);
;
