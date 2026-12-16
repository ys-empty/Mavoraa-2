# Panduan mengirim audit Mavora ke GitHub

Repository tujuan: `ys-empty/Mavora`  
Folder tujuan dalam repository: `supabase/audit/`

Operasi tulis dari koneksi GitHub ChatGPT ditolak oleh GitHub (`403 Resource not accessible by integration`). Karena itu, paket ini belum di-commit ke repository. Gunakan terminal lokal yang sudah login dan memiliki izin push.

## 1. Ekstrak paket

Ekstrak `Mavora_Backend_Audit_2026-11-30.zip` langsung pada root repository `Mavora` sehingga folder `supabase/audit/` bergabung dengan folder `supabase/` yang sudah ada. Jangan menimpa atau menghapus `supabase/migrations/`.

## 2. Buat branch khusus dokumentasi backend

Dari PowerShell di root repository:

```powershell
git switch main
git pull --ff-only origin main
git switch -c docs/mavora-database-audit
```

## 3. Periksa dan commit hanya folder audit

```powershell
git status --short
git add supabase/audit
git diff --cached --stat
git diff --cached --check
git commit -m "docs(supabase): add read-only database audit"
git push -u origin docs/mavora-database-audit
```

## 4. Buka Pull Request

Buat Pull Request dari `docs/mavora-database-audit` ke `main` dengan judul:

`docs(supabase): add read-only database audit`

Jelaskan bahwa PR hanya menambahkan query audit dan dokumentasi. Tidak ada file Flutter, migration, policy, fungsi, trigger, atau data yang diubah. Dengan branch terpisah, pekerjaan frontend dapat berlanjut pada `main` tanpa terganggu.
