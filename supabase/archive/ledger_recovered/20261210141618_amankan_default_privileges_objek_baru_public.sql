-- Hak API untuk objek baru harus diberikan secara eksplisit.
-- Perubahan ini hanya berlaku untuk objek baru yang dibuat oleh postgres.
-- Hak akses objek yang sudah ada tidak berubah.

ALTER DEFAULT PRIVILEGES
FOR ROLE postgres
IN SCHEMA public
REVOKE SELECT, INSERT, UPDATE, DELETE ON TABLES
FROM anon, authenticated, service_role;

ALTER DEFAULT PRIVILEGES
FOR ROLE postgres
IN SCHEMA public
REVOKE EXECUTE ON FUNCTIONS
FROM anon, authenticated, service_role;

ALTER DEFAULT PRIVILEGES
FOR ROLE postgres
IN SCHEMA public
REVOKE USAGE, SELECT ON SEQUENCES
FROM anon, authenticated, service_role;

-- PUBLIC adalah grant bawaan PostgreSQL untuk fungsi baru.
-- REVOKE harus global agar menghapus hak bawaan tersebut.
ALTER DEFAULT PRIVILEGES
FOR ROLE postgres
REVOKE EXECUTE ON FUNCTIONS
FROM PUBLIC;;
