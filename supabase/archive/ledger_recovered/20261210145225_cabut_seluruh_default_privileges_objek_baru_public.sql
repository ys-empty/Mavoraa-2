-- Lapisan pengamanan tambahan: objek baru tidak menerima privilege
-- implisit dari role API. Grant untuk objek baru harus ditambahkan
-- secara eksplisit melalui migration fitur.

ALTER DEFAULT PRIVILEGES
FOR ROLE postgres
IN SCHEMA public
REVOKE ALL PRIVILEGES ON TABLES
FROM anon, authenticated, service_role;

ALTER DEFAULT PRIVILEGES
FOR ROLE postgres
IN SCHEMA public
REVOKE ALL PRIVILEGES ON SEQUENCES
FROM anon, authenticated, service_role;

ALTER DEFAULT PRIVILEGES
FOR ROLE postgres
IN SCHEMA public
REVOKE ALL PRIVILEGES ON FUNCTIONS
FROM anon, authenticated, service_role;

ALTER DEFAULT PRIVILEGES
FOR ROLE postgres
REVOKE EXECUTE ON FUNCTIONS
FROM PUBLIC;;
