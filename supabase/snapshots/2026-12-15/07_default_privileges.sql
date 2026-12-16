-- Snapshot default privileges untuk objek aplikasi yang dibuat oleh role postgres.
-- Default ini tidak memberikan akses objek baru public kepada anon/authenticated/service_role.
-- Default privileges milik supabase_admin tidak diubah karena dikelola oleh Supabase.

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
    REVOKE ALL ON TABLES FROM PUBLIC, anon, authenticated, service_role;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
    REVOKE ALL ON SEQUENCES FROM PUBLIC, anon, authenticated, service_role;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
    REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC, anon, authenticated, service_role;
