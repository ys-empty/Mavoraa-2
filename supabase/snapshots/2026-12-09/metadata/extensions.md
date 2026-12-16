# Inventaris Extension PostgreSQL

Diambil dari project Mavora-Dev pada 9 Desember 2026.

| Extension | Versi | Schema |
|---|---:|---|
| `pg_stat_statements` | 1.11 | `extensions` |
| `pgcrypto` | 1.3 | `extensions` |
| `plpgsql` | 1.0 | `pg_catalog` |
| `supabase_vault` | 0.3.2 | `vault` |
| `uuid-ossp` | 1.1 | `extensions` |

`plpgsql`, `pg_stat_statements`, dan `supabase_vault` merupakan bagian dari lingkungan Supabase/managed PostgreSQL. Jangan mencoba memasang ulang komponen managed secara paksa. Pada project target, periksa ketersediaan extension melalui Dashboard Supabase atau `CREATE EXTENSION IF NOT EXISTS` hanya untuk extension yang diizinkan.

Extension `pgcrypto` dan `uuid-ossp` berada di schema `extensions` pada project sumber. Fungsi `gen_random_uuid()` digunakan sebagai default beberapa kolom; PostgreSQL modern juga menyediakan fungsi tersebut di `pg_catalog`.
