-- Konfigurasi storage dan Realtime yang berhasil dibaca dari project sumber.
-- Hanya bucket MAVORA; schema storage merupakan schema bawaan Supabase.

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
    'mavora-public',
    'mavora-public',
    true,
    5242880,
    ARRAY['image/jpeg','image/png','image/webp']::text[]
)
ON CONFLICT (id) DO UPDATE SET
    name = EXCLUDED.name,
    public = EXCLUDED.public,
    file_size_limit = EXCLUDED.file_size_limit,
    allowed_mime_types = EXCLUDED.allowed_mime_types;

-- Tabel yang saat snapshot masuk publikasi supabase_realtime:
-- public.notifikasi, public.percakapan, public.pesan.
-- DO block ini menambahkan tabel yang belum menjadi anggota publikasi.
DO $mavora_realtime$
DECLARE
    v_table text;
BEGIN
    FOREACH v_table IN ARRAY ARRAY['notifikasi','percakapan','pesan'] LOOP
        IF NOT EXISTS (
            SELECT 1
            FROM pg_publication_tables
            WHERE pubname = 'supabase_realtime'
              AND schemaname = 'public'
              AND tablename = v_table
        ) THEN
            EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE public.%I', v_table);
        END IF;
    END LOOP;
END;
$mavora_realtime$;
