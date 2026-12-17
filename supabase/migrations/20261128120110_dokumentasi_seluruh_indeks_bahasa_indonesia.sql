
-- Tambahkan komentar Bahasa Indonesia pada indeks lama yang belum terdokumentasi.
DO $blok$
DECLARE r record;
BEGIN
  FOR r IN
    SELECT
      i.schemaname,
      i.indexname,
      i.tablename,
      i.indexdef
    FROM pg_indexes i
    JOIN pg_class ci ON ci.relname=i.indexname
    JOIN pg_namespace ni ON ni.oid=ci.relnamespace AND ni.nspname=i.schemaname
    WHERE i.schemaname='public'
      AND obj_description(ci.oid,'pg_class') IS NULL
    ORDER BY i.tablename,i.indexname
  LOOP
    EXECUTE format(
      'COMMENT ON INDEX %I.%I IS %L',
      r.schemaname,
      r.indexname,
      'Indeks pada tabel ' || r.tablename ||
      ' untuk mendukung pencarian, pengurutan, keunikan, atau pemeriksaan relasi. Definisi: ' || r.indexdef
    );
  END LOOP;
END
$blok$;
;
