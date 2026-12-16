# MAVORA — HTTPS Product Share Links

## Yang ditambahkan
- Supabase Edge Function mengeluarkan halaman HTML server-rendered dengan metadata Open Graph (`og:title`, `og:description`, `og:image`) agar WhatsApp dapat membuat preview foto dan detail produk.
- Flutter membagikan foto produk sebagai lampiran dan link HTTPS sebagai caption. Jika foto gagal diunduh, link tetap dibagikan.
- Function membaca schema yang ada: `produk`, `kategori`, `gambar_produk`, dan Storage bucket `mavora-public`.

## Deploy satu kali
Dari root project, pastikan Supabase CLI sudah terpasang dan project sudah siap di-link:

```powershell
supabase login
supabase link --project-ref YOUR_PROJECT_REF
supabase functions deploy share-product --no-verify-jwt
```

Edge Function menggunakan secret `SUPABASE_URL` dan `SUPABASE_SERVICE_ROLE_KEY`. Pastikan keduanya tersedia di Supabase Dashboard → Edge Functions → Secrets. Jangan pernah memasukkan service-role key ke Flutter, Git, atau file `.env` client.

## Tes
Buka URL ini dengan UUID `id_produk` yang benar:

```text
https://YOUR_PROJECT_REF.supabase.co/functions/v1/share-product?id=PRODUCT_UUID
```

Halaman harus menampilkan nama, harga, deskripsi, dan foto produk. Kirim URL HTTPS itu ke WhatsApp dan tunggu preview muncul. WhatsApp dapat menyimpan cache preview; untuk tes ulang tambahkan query versi, misalnya `&v=2`.

## Catatan
- Snapshot SQL project menetapkan bucket `mavora-public` sebagai public dan gambar produk disimpan pada `gambar_produk.storage_path`.
- Halaman menyertakan tombol `mavora://produk/<uuid>`. Agar tombol ini membuka detail produk tertentu, router deep-link Flutter perlu menangani UUID tersebut; halaman web dan preview WhatsApp tetap berfungsi tanpa router tersebut.
- Lampiran foto dari share sheet adalah media terpisah; WhatsApp akan menampilkan foto bersama caption berisi link HTTPS. WhatsApp juga dapat mengambil preview tautan dari metadata Open Graph.
