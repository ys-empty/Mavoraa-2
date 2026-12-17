
-- Dokumentasi seluruh tabel dan kolom Mavora dalam Bahasa Indonesia.
-- Migrasi ini hanya menambahkan komentar; tidak mengubah data atau aturan akses.

DO $blok$
DECLARE
    r record;
BEGIN
    FOR r IN
        SELECT * FROM (VALUES
            ('detail_pesanan', 'Menyimpan rincian setiap produk yang tercatat dalam satu pesanan. Nama dan harga disalin sebagai snapshot agar riwayat tetap terbaca meskipun data produk berubah.'),
            ('favorit', 'Relasi produk yang disimpan sebagai favorit oleh mahasiswa. Kunci utama gabungan mencegah satu produk disimpan berulang oleh pengguna yang sama.'),
            ('gambar_produk', 'Menyimpan metadata dan jalur berkas gambar produk pada Supabase Storage. Berkas fisik berada di bucket, bukan di dalam tabel ini.'),
            ('kata_terlarang', 'Kamus kata atau frasa yang diperiksa pada konten aplikasi. Kolom tindakan dan status menentukan cara kata tersebut diproses.'),
            ('kategori', 'Daftar kategori referensi untuk mengelompokkan produk pada katalog.'),
            ('keranjang', 'Daftar produk dan kuantitas yang ingin dipesan oleh mahasiswa sebelum proses checkout.'),
            ('laporan_produk', 'Menyimpan laporan pengguna terhadap produk. Fitur laporan sedang dievaluasi untuk dihentikan sesuai keputusan produk Mavora.'),
            ('mahasiswa', 'Data utama akun mahasiswa Mavora yang terhubung satu-ke-satu dengan akun Supabase Auth.'),
            ('notifikasi', 'Menyimpan pemberitahuan untuk mahasiswa, termasuk pesan baru, pesanan, dan perubahan status fitur.'),
            ('pengikut', 'Menyimpan relasi mengikuti antar-mahasiswa. Saat ini belum memiliki policy RLS langsung dan akses perlu melalui fungsi yang tervalidasi.'),
            ('peran_pengguna', 'Menyimpan peran khusus pengguna untuk kebutuhan otorisasi internal, seperti admin atau moderator.'),
            ('percakapan', 'Menyimpan satu ruang percakapan antara pembeli dan penjual yang terkait dengan sebuah produk.'),
            ('pesan', 'Menyimpan isi pesan dalam percakapan, termasuk pengirim, waktu pengiriman, dan waktu pesan dibaca.'),
            ('pesanan', 'Menyimpan transaksi antara pembeli dan penjual, termasuk nilai pembayaran, lokasi serah terima, dan status pesanan.'),
            ('produk', 'Menyimpan informasi inti produk yang ditawarkan oleh mahasiswa pada katalog Mavora.'),
            ('profil_pengguna', 'Menyimpan informasi profil publik tambahan milik mahasiswa, seperti nama tampilan, username, bio, dan foto profil.'),
            ('riwayat_stok', 'Mencatat perubahan jumlah stok produk beserta pelaku, jumlah sebelum dan sesudah perubahan, serta kaitan transaksi jika tersedia.'),
            ('toko', 'Menyimpan identitas dan informasi toko milik mahasiswa, termasuk kontak, alamat, koordinat, dan foto toko.'),
            ('ulasan', 'Menyimpan ulasan pembeli terhadap penjual yang dikaitkan dengan pesanan. Penggunaan rating penjual sedang dievaluasi sesuai keputusan produk Mavora.'),
            ('ulasan_aplikasi', 'Menyimpan penilaian mahasiswa terhadap aplikasi Mavora, terpisah dari ulasan penjual.')
        ) AS daftar(nama_tabel, komentar)
    LOOP
        EXECUTE format('COMMENT ON TABLE public.%I IS %L', r.nama_tabel, r.komentar);
    END LOOP;

    FOR r IN
        SELECT * FROM (VALUES
            ('detail_pesanan','id_detail','Identitas unik untuk satu baris rincian pesanan.'),
            ('detail_pesanan','id_pesanan','Referensi ke pesanan yang memuat rincian ini.'),
            ('detail_pesanan','id_produk','Referensi ke produk yang dipesan. Relasi ini dipertahankan untuk menjaga keterkaitan riwayat dengan produk.'),
            ('detail_pesanan','nama_produk','Nama produk pada saat transaksi dibuat; disimpan sebagai snapshot riwayat.'),
            ('detail_pesanan','harga_satuan','Harga satu unit produk pada saat transaksi dibuat dalam rupiah.'),
            ('detail_pesanan','jumlah','Jumlah unit produk yang dibeli pada transaksi.'),
            ('detail_pesanan','subtotal','Nilai harga satuan dikalikan jumlah unit dalam rupiah.'),
            ('detail_pesanan','dibuat_pada','Waktu rincian pesanan dibuat.'),

            ('favorit','id_mahasiswa','Mahasiswa yang menyimpan produk sebagai favorit.'),
            ('favorit','id_produk','Produk yang disimpan sebagai favorit.'),
            ('favorit','dibuat_pada','Waktu produk ditambahkan ke daftar favorit.'),

            ('gambar_produk','id_gambar','Identitas unik metadata gambar produk.'),
            ('gambar_produk','id_produk','Produk yang memiliki gambar ini.'),
            ('gambar_produk','storage_path','Jalur objek gambar di bucket Supabase Storage mavora-public.'),
            ('gambar_produk','urutan','Urutan tampilan gambar pada halaman produk; nilai yang lebih kecil ditampilkan lebih dahulu.'),
            ('gambar_produk','dibuat_pada','Waktu metadata gambar dibuat.'),

            ('kata_terlarang','id_kata','Identitas unik entri kamus kata terlarang.'),
            ('kata_terlarang','kata','Kata atau frasa yang dicocokkan terhadap konten kiriman pengguna.'),
            ('kata_terlarang','kategori','Kelompok pelanggaran atau jenis kata yang dicatat.'),
            ('kata_terlarang','tindakan','Perlakuan terhadap kata yang cocok, misalnya sensor atau tolak.'),
            ('kata_terlarang','status','Menentukan apakah entri kamus sedang aktif untuk pemeriksaan.'),
            ('kata_terlarang','dibuat_pada','Waktu entri kamus ditambahkan.'),

            ('kategori','id_kategori','Identitas unik kategori produk.'),
            ('kategori','nama_kategori','Nama kategori yang ditampilkan kepada pengguna.'),
            ('kategori','slug','Bentuk nama kategori yang disederhanakan untuk identifikasi atau alamat yang konsisten.'),
            ('kategori','deskripsi','Keterangan singkat mengenai kategori.'),
            ('kategori','status','Status kategori; kategori aktif dapat dipilih pada formulir produk.'),
            ('kategori','urutan','Nomor pengurutan kategori pada antarmuka.'),
            ('kategori','dibuat_pada','Waktu kategori dibuat.'),
            ('kategori','diperbarui_pada','Waktu terakhir informasi kategori diperbarui.'),

            ('keranjang','id_keranjang','Identitas unik satu baris item keranjang.'),
            ('keranjang','id_mahasiswa','Pemilik keranjang atau mahasiswa yang akan memesan.'),
            ('keranjang','id_produk','Produk yang dimasukkan ke keranjang.'),
            ('keranjang','jumlah','Jumlah unit produk yang diminta.'),
            ('keranjang','ditambahkan_pada','Waktu produk pertama kali dimasukkan ke keranjang.'),
            ('keranjang','diperbarui_pada','Waktu terakhir jumlah atau informasi item keranjang diubah.'),

            ('laporan_produk','id_laporan','Identitas unik laporan produk.'),
            ('laporan_produk','id_pelapor','Mahasiswa yang membuat laporan.'),
            ('laporan_produk','id_produk','Produk yang dilaporkan.'),
            ('laporan_produk','alasan','Alasan utama laporan produk.'),
            ('laporan_produk','keterangan','Penjelasan tambahan dari pelapor jika tersedia.'),
            ('laporan_produk','status','Status penanganan laporan pada rancangan moderasi lama.'),
            ('laporan_produk','id_moderator','Mahasiswa dengan peran moderator yang menangani laporan, jika ada.'),
            ('laporan_produk','dibuat_pada','Waktu laporan dibuat.'),
            ('laporan_produk','diperbarui_pada','Waktu terakhir laporan diperbarui.'),

            ('mahasiswa','id','Identitas mahasiswa yang juga menjadi ID akun pada auth.users.'),
            ('mahasiswa','nim','Nomor Induk Mahasiswa; harus terdiri dari 10 digit dan bersifat unik.'),
            ('mahasiswa','nama','Nama lengkap mahasiswa.'),
            ('mahasiswa','email','Alamat email kampus mahasiswa dan harus sesuai dengan NIM.'),
            ('mahasiswa','prodi','Program studi mahasiswa, jika diisi.'),
            ('mahasiswa','nomor_whatsapp','Nomor WhatsApp mahasiswa dalam format angka, jika diisi.'),
            ('mahasiswa','status','Status keaktifan akun mahasiswa yang digunakan dalam pemeriksaan akses.'),
            ('mahasiswa','email_terverifikasi_pada','Waktu email kampus dikonfirmasi melalui Supabase Auth.'),
            ('mahasiswa','dibuat_pada','Waktu data mahasiswa dibuat.'),
            ('mahasiswa','diperbarui_pada','Waktu terakhir data mahasiswa diperbarui.'),

            ('notifikasi','id_notifikasi','Identitas unik notifikasi.'),
            ('notifikasi','id_mahasiswa','Mahasiswa penerima notifikasi.'),
            ('notifikasi','jenis','Kode jenis notifikasi untuk menentukan perilaku atau tampilan notifikasi.'),
            ('notifikasi','judul','Judul singkat notifikasi.'),
            ('notifikasi','isi','Isi atau ringkasan pesan notifikasi.'),
            ('notifikasi','data','Data tambahan terstruktur dalam format JSON, misalnya ID percakapan, produk, atau pesanan.'),
            ('notifikasi','dibaca_pada','Waktu notifikasi dibaca; NULL berarti belum dibaca.'),
            ('notifikasi','dibuat_pada','Waktu notifikasi dibuat.'),

            ('pengikut','id_pengikut','Mahasiswa yang mengikuti akun mahasiswa lain.'),
            ('pengikut','id_diikuti','Mahasiswa yang menjadi target atau akun yang diikuti.'),
            ('pengikut','dibuat_pada','Waktu relasi mengikuti dibuat.'),

            ('peran_pengguna','id_mahasiswa','Mahasiswa yang diberi peran khusus.'),
            ('peran_pengguna','peran','Nama peran otorisasi, misalnya admin atau moderator.'),
            ('peran_pengguna','dibuat_pada','Waktu peran diberikan kepada mahasiswa.'),

            ('percakapan','id_percakapan','Identitas unik ruang percakapan.'),
            ('percakapan','id_produk','Produk yang menjadi konteks percakapan.'),
            ('percakapan','id_pembeli','Mahasiswa yang memulai percakapan sebagai pembeli.'),
            ('percakapan','id_penjual','Mahasiswa pemilik produk yang menjadi lawan percakapan.'),
            ('percakapan','pesan_terakhir','Ringkasan isi pesan terakhir untuk daftar percakapan.'),
            ('percakapan','pesan_terakhir_pada','Waktu pesan terakhir dikirim.'),
            ('percakapan','dibuat_pada','Waktu ruang percakapan dibuat.'),
            ('percakapan','diperbarui_pada','Waktu terakhir ringkasan atau isi percakapan diperbarui.'),

            ('pesan','id_pesan','Identitas unik pesan.'),
            ('pesan','id_percakapan','Ruang percakapan tempat pesan dikirim.'),
            ('pesan','id_pengirim','Mahasiswa yang mengirim pesan.'),
            ('pesan','isi_pesan','Isi teks pesan yang dikirim pengguna.'),
            ('pesan','dibuat_pada','Waktu pesan dikirim.'),
            ('pesan','dibaca_pada','Waktu pesan dibaca oleh peserta lain; NULL berarti belum dibaca.'),

            ('pesanan','id_pesanan','Identitas unik transaksi atau pesanan.'),
            ('pesanan','nomor_pesanan','Nomor pesanan yang dibuat otomatis dan ditampilkan sebagai referensi transaksi.'),
            ('pesanan','id_pembeli','Mahasiswa yang melakukan pembelian.'),
            ('pesanan','id_penjual','Mahasiswa yang menjual produk pada pesanan.'),
            ('pesanan','total_harga','Jumlah harga seluruh barang dalam pesanan sebelum biaya layanan.'),
            ('pesanan','biaya_layanan','Biaya layanan yang ditambahkan pada pesanan.'),
            ('pesanan','total_bayar','Jumlah akhir yang harus dibayar pembeli dalam rupiah.'),
            ('pesanan','metode_pembayaran','Metode pembayaran yang digunakan; rancangan saat ini menggunakan COD.'),
            ('pesanan','lokasi_serah_terima','Pilihan lokasi penyerahan barang yang disepakati.'),
            ('pesanan','alamat_serah_terima','Alamat tambahan untuk penyerahan barang jika diperlukan.'),
            ('pesanan','status_pesanan','Tahapan proses transaksi, mulai dari menunggu konfirmasi hingga selesai atau dibatalkan.'),
            ('pesanan','status_pembayaran','Status pembayaran pesanan.'),
            ('pesanan','stok_dikembalikan','Penanda bahwa stok barang telah dikembalikan ketika pesanan ditolak atau dibatalkan.'),
            ('pesanan','dibuat_pada','Waktu pesanan dibuat.'),
            ('pesanan','diperbarui_pada','Waktu terakhir status atau informasi pesanan diperbarui.'),
            ('pesanan','selesai_pada','Waktu pesanan dinyatakan selesai, jika sudah selesai.'),

            ('produk','id_produk','Identitas unik produk.'),
            ('produk','id_mahasiswa','Mahasiswa pemilik atau penjual produk.'),
            ('produk','id_kategori','Kategori yang digunakan untuk mengelompokkan produk.'),
            ('produk','nama_produk','Nama produk yang ditampilkan pada katalog dan halaman detail.'),
            ('produk','deskripsi','Penjelasan produk, kondisi, dan informasi lain dari penjual.'),
            ('produk','harga','Harga produk dalam rupiah. Aturan minimum yang direncanakan adalah Rp1.000.'),
            ('produk','stok','Jumlah unit produk yang tersedia untuk dijual.'),
            ('produk','kondisi','Kondisi barang, misalnya baru atau bekas.'),
            ('produk','lokasi_cod','Pilihan lokasi serah terima atau COD yang disediakan untuk produk.'),
            ('produk','status_moderasi','Status pemeriksaan konten produk pada rancangan moderasi saat ini.'),
            ('produk','status_produk','Status ketersediaan produk pada katalog, misalnya tersedia, terjual, atau nonaktif.'),
            ('produk','catatan_moderasi','Catatan terkait hasil pemeriksaan atau moderasi produk, jika ada.'),
            ('produk','id_moderator','Mahasiswa yang melakukan moderasi produk, jika ada.'),
            ('produk','ditinjau_pada','Waktu produk ditinjau oleh moderator, jika ada.'),
            ('produk','jumlah_dilihat','Jumlah tampilan halaman produk yang tercatat.'),
            ('produk','dibuat_pada','Waktu produk dibuat.'),
            ('produk','diperbarui_pada','Waktu terakhir informasi produk diperbarui.'),

            ('profil_pengguna','id_mahasiswa','Pemilik profil; merujuk ke data mahasiswa.'),
            ('profil_pengguna','username','Nama pengguna unik yang digunakan untuk identitas profil.'),
            ('profil_pengguna','nama_tampilan','Nama yang ditampilkan pada profil dan interaksi aplikasi.'),
            ('profil_pengguna','bio','Deskripsi singkat tentang pengguna.'),
            ('profil_pengguna','foto_profil_path','Jalur foto profil pada bucket Supabase Storage mavora-public.'),
            ('profil_pengguna','dibuat_pada','Waktu profil dibuat.'),
            ('profil_pengguna','diperbarui_pada','Waktu terakhir profil diperbarui.'),

            ('riwayat_stok','id_riwayat_stok','Identitas unik catatan perubahan stok.'),
            ('riwayat_stok','id_produk','Produk yang stoknya berubah; dapat NULL jika produk sudah tidak tersedia.'),
            ('riwayat_stok','id_mahasiswa','Mahasiswa yang melakukan atau menjadi penanggung jawab perubahan stok.'),
            ('riwayat_stok','jenis_perubahan','Jenis perubahan stok, seperti penambahan, pemesanan, pembatalan, atau penyesuaian.'),
            ('riwayat_stok','jumlah_perubahan','Nilai perubahan stok; positif menambah stok dan negatif mengurangi stok.'),
            ('riwayat_stok','stok_sebelum','Jumlah stok sebelum perubahan dilakukan.'),
            ('riwayat_stok','stok_sesudah','Jumlah stok setelah perubahan dilakukan.'),
            ('riwayat_stok','id_pesanan','Pesanan yang menyebabkan perubahan stok, jika perubahan berasal dari transaksi.'),
            ('riwayat_stok','catatan','Keterangan tambahan mengenai perubahan stok.'),
            ('riwayat_stok','dibuat_pada','Waktu perubahan stok dicatat.'),

            ('toko','id_toko','Identitas unik toko.'),
            ('toko','id_mahasiswa','Mahasiswa pemilik toko; satu mahasiswa hanya memiliki satu toko.'),
            ('toko','nama_toko','Nama toko yang ditampilkan pada daftar dan profil toko.'),
            ('toko','bio','Deskripsi singkat toko.'),
            ('toko','nomor_whatsapp','Nomor WhatsApp yang dapat dihubungi untuk urusan toko.'),
            ('toko','alamat','Alamat toko atau lokasi yang digunakan sebagai informasi penjual.'),
            ('toko','foto_toko_path','Jalur foto toko pada bucket Supabase Storage mavora-public.'),
            ('toko','latitude','Koordinat lintang lokasi toko.'),
            ('toko','longitude','Koordinat bujur lokasi toko.'),
            ('toko','status','Status operasional toko, aktif atau nonaktif.'),
            ('toko','dibuat_pada','Waktu toko dibuat.'),
            ('toko','diperbarui_pada','Waktu terakhir informasi toko diperbarui.'),

            ('ulasan','id_ulasan','Identitas unik ulasan.'),
            ('ulasan','id_pesanan','Pesanan yang menjadi dasar pemberian ulasan.'),
            ('ulasan','id_pembeli','Mahasiswa yang memberikan ulasan.'),
            ('ulasan','id_penjual','Mahasiswa yang menerima ulasan.'),
            ('ulasan','rating','Nilai penilaian penjual dengan rentang 1 sampai 5.'),
            ('ulasan','komentar','Komentar pembeli terhadap pengalaman transaksi, jika diberikan.'),
            ('ulasan','dibuat_pada','Waktu ulasan dibuat.'),

            ('ulasan_aplikasi','id_mahasiswa','Mahasiswa yang memberikan penilaian aplikasi.'),
            ('ulasan_aplikasi','rating','Nilai penilaian aplikasi dengan rentang 1 sampai 5.'),
            ('ulasan_aplikasi','dibuat_pada','Waktu penilaian aplikasi pertama kali dibuat.'),
            ('ulasan_aplikasi','diperbarui_pada','Waktu terakhir penilaian aplikasi diperbarui.')
        ) AS daftar(nama_tabel, nama_kolom, komentar)
    LOOP
        EXECUTE format(
            'COMMENT ON COLUMN public.%I.%I IS %L',
            r.nama_tabel,
            r.nama_kolom,
            r.komentar
        );
    END LOOP;
END
$blok$;
;
