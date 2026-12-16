# Petunjuk sinkronisasi ke repository Mavora

## 1. Ekstrak dan tinjau

Ekstrak ZIP ini di luar folder repository terlebih dahulu. Buka `README.md` dan audit konsolidasi. Jangan menyalin folder secara buta sebelum memeriksa `git status`.

## 2. Gabungkan ke repository

Buka PowerShell pada root repository `ys-empty/Mavora`, lalu jalankan:

```powershell
git switch docs/mavora-database-audit
git pull origin docs/mavora-database-audit

# Ganti lokasi sumber sesuai lokasi hasil ekstrak ZIP.
$paket = "C:\Path\Mavora-Database-Release-2026-12-15"
New-Item -ItemType Directory -Force .\supabase\migrations, .\supabase\audit, .\supabase\snapshots | Out-Null
Copy-Item "$paket\supabase\migrations\*.sql" ".\supabase\migrations\" -Force
Copy-Item "$paket\supabase\audit\*" ".\supabase\audit\" -Recurse -Force
Copy-Item "$paket\supabase\snapshots\2026-12-15" ".\supabase\snapshots\" -Recurse -Force

git status --short
Get-ChildItem .\supabase\migrations\*.sql | Sort-Object Name | Select-Object -ExpandProperty Name
```

Pastikan tidak ada dua file dengan versi timestamp sama. Pertahankan semua migration lama dalam repository.

## 3. Periksa diff dan commit

```powershell
git diff -- .\supabase
git add .\supabase\migrations .\supabase\audit .\supabase\snapshots\2026-12-15
git commit -m "docs(db): consolidate Mavora Supabase migrations 2026-12-15"
git push origin docs/mavora-database-audit
```

## 4. Jangan jalankan ulang pada Mavora-Dev

Mavora-Dev sudah mencatat delapan versi migration tanggal 15 Desember ini. Untuk sinkronisasi repository, cukup tambahkan file migration ke Git. **Jangan menjalankan `supabase db push` terhadap project live hanya untuk memasukkan file-file ini.**

Sebelum menerapkan pada project lain, periksa migration history dan backup database tujuan. Untuk database lokal baru, lakukan pengujian reset/replay secara terpisah sebelum dipakai tim.

## Catatan revisi Stage 2

File migration aktif Stage 2 mempertahankan semua perubahan struktur dan data dari migration yang telah diterapkan, tetapi mengganti pemeriksaan jumlah baris yang sebelumnya mengunci tepat 5 percakapan, 5 pesan, dan 1 produk dengan pemeriksaan invariant yang tidak bergantung pada jumlah data. SQL awal yang diterapkan disimpan di `supabase/audit/arsip_migration_terapkan/` untuk jejak audit.

Versi migration `20261215081324` sudah tercatat pada Mavora-Dev; file yang disalin ke repository tidak akan membuat migration live tersebut diterapkan ulang.
