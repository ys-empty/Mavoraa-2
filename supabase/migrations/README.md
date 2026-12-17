# Migration aktif MAVORA

Folder ini hanya memuat migration yang telah dicocokkan dengan migration ledger
project Supabase Mavora-Dev pada pemeriksaan 16 Desember 2026.

Delapan file SQL tanggal 15 Desember 2026 di folder ini tercatat pada ledger live.
**Jangan jalankan ulang file-file tersebut pada project Mavora-Dev yang sama.**

Pada saat audit, ledger live memuat 37 versi migration, sedangkan folder ini
memuat 8 file migration individual yang cocok dengan 8 versi terbaru. Dua puluh
sembilan migration sebelumnya tidak tersedia sebagai file individual pada folder
aktif. Jangan membuat ulang isinya hanya berdasarkan nama migration atau menebak
isi SQL dari snapshot.

File yang tidak tercatat di ledger atau masih memakai schema lama disimpan di
`supabase/archive/legacy_migrations/`, bukan di folder ini.
Lihat `supabase/audit/AUDIT_MIGRATION_MAVORA_2026-12-16.md` untuk rincian audit,
perbandingan branch, dan batas kelengkapan rekonstruksi.
