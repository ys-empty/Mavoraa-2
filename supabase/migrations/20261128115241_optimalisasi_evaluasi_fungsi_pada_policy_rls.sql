
-- Mengoptimalkan fungsi identitas dan pemeriksaan akun pada policy RLS.
-- Pemanggilan yang tidak bergantung pada baris dibungkus SELECT agar
-- PostgreSQL dapat menghitungnya sebagai initPlan per pernyataan.
-- Predikat yang bergantung pada kolom baris, seperti mahasiswa_aktif(id),
-- sengaja tidak dibungkus.

DO $blok$
DECLARE
    r record;
    v_using text;
    v_check text;
    v_sql text;
BEGIN
    FOR r IN
        SELECT tablename, policyname, qual, with_check
        FROM pg_policies
        WHERE schemaname = 'public'
          AND (
            coalesce(qual, '') ILIKE '%auth.uid()%'
            OR coalesce(with_check, '') ILIKE '%auth.uid()%'
          )
    LOOP
        v_using := r.qual;
        v_check := r.with_check;

        IF v_using IS NOT NULL THEN
            v_using := replace(v_using, 'auth.uid()', '(SELECT auth.uid())');
            v_using := replace(v_using, 'akun_aktif()', '(SELECT public.akun_aktif())');
            v_using := replace(v_using, 'is_admin()', '(SELECT public.is_admin())');
            v_using := replace(v_using, 'is_staff()', '(SELECT public.is_staff())');
        END IF;

        IF v_check IS NOT NULL THEN
            v_check := replace(v_check, 'auth.uid()', '(SELECT auth.uid())');
            v_check := replace(v_check, 'akun_aktif()', '(SELECT public.akun_aktif())');
            v_check := replace(v_check, 'is_admin()', '(SELECT public.is_admin())');
            v_check := replace(v_check, 'is_staff()', '(SELECT public.is_staff())');
        END IF;

        v_sql := format('ALTER POLICY %I ON public.%I', r.policyname, r.tablename);

        IF v_using IS NOT NULL THEN
            v_sql := v_sql || format(' USING (%s)', v_using);
        END IF;

        IF v_check IS NOT NULL THEN
            v_sql := v_sql || format(' WITH CHECK (%s)', v_check);
        END IF;

        EXECUTE v_sql;
    END LOOP;
END
$blok$;
;
