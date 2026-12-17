-- MAVORA: remove forbidden words from product names/descriptions automatically.
begin;

create or replace function public.mavora_strip_forbidden_words(p_text text)
returns text
language plpgsql
security definer
set search_path = ''
as $function$
declare
    v_result text := coalesce(p_text, '');
    v_word text;
    v_pattern text;
begin
    for v_word in
        select lower(pg_catalog.btrim(k.kata))
          from public.kata_terlarang k
         where k.status = 'aktif'
           and pg_catalog.btrim(k.kata) <> ''
           and k.kata ~ '^[[:alnum:] ]+$'
         order by char_length(k.kata) desc
    loop
        v_pattern := '(^|[^[:alnum:]_])'
            || pg_catalog.regexp_replace(v_word, '[[:space:]]+', '[[:space:]]+', 'g')
            || '($|[^[:alnum:]_])';
        v_result := pg_catalog.regexp_replace(v_result, v_pattern, E'\\1\\2', 'gi');
    end loop;

    v_result := pg_catalog.regexp_replace(v_result, '[[:blank:]]{2,}', ' ', 'g');
    v_result := pg_catalog.regexp_replace(v_result, '([[:blank:]])([,.;:!?])', E'\\2', 'g');
    v_result := pg_catalog.regexp_replace(v_result, '^[[:space:]]+|[[:space:]]+$', '', 'g');
    return v_result;
end;
$function$;

revoke all on function public.mavora_strip_forbidden_words(text)
    from public, anon, authenticated;

create or replace function public.mavora_sanitize_product_fields(
    p_nama_produk text,
    p_deskripsi text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
    v_name text;
    v_description text;
begin
    if auth.uid() is null or not public.akun_aktif() then
        raise exception 'Sesi mahasiswa aktif diperlukan.';
    end if;

    v_name := public.mavora_strip_forbidden_words(p_nama_produk);
    v_description := public.mavora_strip_forbidden_words(p_deskripsi);

    if char_length(pg_catalog.btrim(coalesce(v_name, ''))) = 0 then
        raise exception 'Nama produk kosong setelah kata terlarang dihapus. Gunakan nama lain.';
    end if;
    if char_length(pg_catalog.btrim(coalesce(v_description, ''))) = 0 then
        raise exception 'Deskripsi kosong setelah kata terlarang dihapus. Perbaiki deskripsi.';
    end if;

    return pg_catalog.jsonb_build_object(
        'nama_produk', v_name,
        'deskripsi', v_description
    );
end;
$function$;

revoke all on function public.mavora_sanitize_product_fields(text, text)
    from public, anon, authenticated;
grant execute on function public.mavora_sanitize_product_fields(text, text)
    to authenticated;

create or replace function public.mavora_filter_product_forbidden_words()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
begin
    new.nama_produk := public.mavora_strip_forbidden_words(new.nama_produk);
    new.deskripsi := public.mavora_strip_forbidden_words(new.deskripsi);

    if char_length(pg_catalog.btrim(coalesce(new.nama_produk, ''))) = 0 then
        raise exception 'Nama produk kosong setelah kata terlarang dihapus. Gunakan nama lain.';
    end if;
    if char_length(pg_catalog.btrim(coalesce(new.deskripsi, ''))) = 0 then
        raise exception 'Deskripsi kosong setelah kata terlarang dihapus. Perbaiki deskripsi.';
    end if;

    return new;
end;
$function$;

revoke all on function public.mavora_filter_product_forbidden_words()
    from public, anon, authenticated;

drop trigger if exists trg_mavora_filter_product_forbidden_words_insert on public.produk;
drop trigger if exists trg_mavora_filter_product_forbidden_words_update on public.produk;

create trigger trg_mavora_filter_product_forbidden_words_insert
before insert on public.produk
for each row execute function public.mavora_filter_product_forbidden_words();

create trigger trg_mavora_filter_product_forbidden_words_update
before update of nama_produk, deskripsi on public.produk
for each row execute function public.mavora_filter_product_forbidden_words();

with cleaned as (
    select p.id_produk,
           public.mavora_strip_forbidden_words(p.nama_produk) as clean_name,
           public.mavora_strip_forbidden_words(p.deskripsi) as clean_description
      from public.produk p
)
update public.produk p
   set nama_produk = case
           when pg_catalog.btrim(cleaned.clean_name) = '' then 'Produk dinonaktifkan'
           else cleaned.clean_name
       end,
       deskripsi = case
           when pg_catalog.btrim(cleaned.clean_description) = '' then 'Deskripsi perlu diperbarui oleh penjual.'
           else cleaned.clean_description
       end,
       status_produk = case
           when pg_catalog.btrim(cleaned.clean_name) = '' then 'nonaktif'
           else p.status_produk
       end
  from cleaned
 where p.id_produk = cleaned.id_produk
   and (p.nama_produk is distinct from cleaned.clean_name
        or p.deskripsi is distinct from cleaned.clean_description
        or (pg_catalog.btrim(cleaned.clean_name) = '' and p.status_produk <> 'nonaktif'));

drop function if exists public.mavora_is_following(uuid);
drop function if exists public.mavora_set_follow(uuid, boolean);
drop function if exists public.get_mavora_social_counts();
revoke all on table public.pengikut from anon, authenticated;

commit;;
