# Inventaris Extension PostgreSQL

Diperiksa pada project Supabase Mavora-Dev tanggal 10 Desember 2026.

| Extension | Versi | Schema |
|---|---:|---|
| `pg_stat_statements` | 1.11 | `extensions` |
| `pgcrypto` | 1.3 | `extensions` |
| `plpgsql` | 1.0 | `pg_catalog` |
| `supabase_vault` | 0.3.2 | `vault` |
| `uuid-ossp` | 1.1 | `extensions` |

`plpgsql`, `pg_stat_statements`, dan `supabase_vault` merupakan bagian dari lingkungan PostgreSQL/Supabase terkelola. Jangan memaksa pemasangan ulang komponen managed.

Pada project target, periksa ketersediaan extension melalui Dashboard Supabase. Gunakan `CREATE EXTENSION IF NOT EXISTS` hanya untuk extension yang memang tersedia dan diizinkan pada project tersebut.

Extension `pgcrypto` dan `uuid-ossp` berada pada schema `extensions` di project sumber. Fungsi `gen_random_uuid()` digunakan sebagai default beberapa kolom; PostgreSQL modern juga menyediakan fungsi tersebut di `pg_catalog`.
