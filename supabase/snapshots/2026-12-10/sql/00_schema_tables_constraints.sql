-- Snapshot struktur tabel Mavora-Dev dari database live, 2026-12-09.
-- Tidak berisi data operasional/personal.

CREATE SCHEMA IF NOT EXISTS private;

-- ============================================================
-- TABEL
-- ============================================================

CREATE TABLE public.favorit (
    id_mahasiswa uuid NOT NULL,
    id_produk uuid NOT NULL,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.favorit IS 'Relasi produk yang disimpan sebagai favorit oleh mahasiswa. Kunci utama gabungan mencegah satu produk disimpan berulang oleh pengguna yang sama.';
COMMENT ON COLUMN public.favorit.id_mahasiswa IS 'Mahasiswa yang menyimpan produk sebagai favorit.';
COMMENT ON COLUMN public.favorit.id_produk IS 'Produk yang disimpan sebagai favorit.';
COMMENT ON COLUMN public.favorit.dibuat_pada IS 'Waktu produk ditambahkan ke daftar favorit.';

CREATE TABLE public.gambar_produk (
    id_gambar uuid DEFAULT gen_random_uuid() NOT NULL,
    id_produk uuid NOT NULL,
    storage_path text NOT NULL,
    urutan smallint NOT NULL,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.gambar_produk IS 'Menyimpan metadata dan jalur berkas gambar produk pada Supabase Storage. Berkas fisik berada di bucket, bukan di dalam tabel ini.';
COMMENT ON COLUMN public.gambar_produk.id_gambar IS 'Identitas unik metadata gambar produk.';
COMMENT ON COLUMN public.gambar_produk.id_produk IS 'Produk yang memiliki gambar ini.';
COMMENT ON COLUMN public.gambar_produk.storage_path IS 'Jalur objek gambar di bucket Supabase Storage mavora-public.';
COMMENT ON COLUMN public.gambar_produk.urutan IS 'Urutan tampilan gambar pada halaman produk; nilai yang lebih kecil ditampilkan lebih dahulu.';
COMMENT ON COLUMN public.gambar_produk.dibuat_pada IS 'Waktu metadata gambar dibuat.';

CREATE TABLE public.kata_terlarang (
    id_kata uuid DEFAULT gen_random_uuid() NOT NULL,
    kata character varying(100) NOT NULL,
    kategori character varying(24) NOT NULL,
    tindakan character varying(10) DEFAULT 'tolak'::character varying NOT NULL,
    status character varying(12) DEFAULT 'aktif'::character varying NOT NULL,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.kata_terlarang IS 'Kamus kata atau frasa yang diperiksa pada konten aplikasi. Kolom tindakan dan status menentukan cara kata tersebut diproses.';
COMMENT ON COLUMN public.kata_terlarang.id_kata IS 'Identitas unik entri kamus kata terlarang.';
COMMENT ON COLUMN public.kata_terlarang.kata IS 'Kata atau frasa yang dicocokkan terhadap konten kiriman pengguna.';
COMMENT ON COLUMN public.kata_terlarang.kategori IS 'Kelompok pelanggaran atau jenis kata yang dicatat.';
COMMENT ON COLUMN public.kata_terlarang.tindakan IS 'Seluruh kata aktif selalu menggunakan tindakan tolak. Kiriman yang mengandung kata ini tidak disimpan.';
COMMENT ON COLUMN public.kata_terlarang.status IS 'Menentukan apakah entri kamus sedang aktif untuk pemeriksaan.';
COMMENT ON COLUMN public.kata_terlarang.dibuat_pada IS 'Waktu entri kamus ditambahkan.';

CREATE TABLE public.kategori (
    id_kategori uuid DEFAULT gen_random_uuid() NOT NULL,
    nama_kategori character varying(100) NOT NULL,
    slug character varying(110) NOT NULL,
    deskripsi character varying(255),
    status character varying(12) DEFAULT 'aktif'::character varying NOT NULL,
    urutan smallint DEFAULT 0 NOT NULL,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui_pada timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.kategori IS 'Daftar kategori referensi untuk mengelompokkan produk pada katalog.';
COMMENT ON COLUMN public.kategori.id_kategori IS 'Identitas unik kategori produk.';
COMMENT ON COLUMN public.kategori.nama_kategori IS 'Nama kategori yang ditampilkan kepada pengguna.';
COMMENT ON COLUMN public.kategori.slug IS 'Bentuk nama kategori yang disederhanakan untuk identifikasi atau alamat yang konsisten.';
COMMENT ON COLUMN public.kategori.deskripsi IS 'Keterangan singkat mengenai kategori.';
COMMENT ON COLUMN public.kategori.status IS 'Status kategori; kategori aktif dapat dipilih pada formulir produk.';
COMMENT ON COLUMN public.kategori.urutan IS 'Nomor pengurutan kategori pada antarmuka.';
COMMENT ON COLUMN public.kategori.dibuat_pada IS 'Waktu kategori dibuat.';
COMMENT ON COLUMN public.kategori.diperbarui_pada IS 'Waktu terakhir informasi kategori diperbarui.';

CREATE TABLE public.mahasiswa (
    id uuid NOT NULL,
    nim character varying(10) NOT NULL,
    nama character varying(100) NOT NULL,
    email character varying(150) NOT NULL,
    nomor_whatsapp character varying(20),
    status character varying(24) DEFAULT 'menunggu_verifikasi'::character varying NOT NULL,
    email_terverifikasi_pada timestamp with time zone,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui_pada timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.mahasiswa IS 'Data utama akun mahasiswa Mavora yang terhubung satu-ke-satu dengan akun Supabase Auth.';
COMMENT ON COLUMN public.mahasiswa.id IS 'Identitas mahasiswa yang juga menjadi ID akun pada auth.users.';
COMMENT ON COLUMN public.mahasiswa.nim IS 'Nomor Induk Mahasiswa; harus terdiri dari 10 digit dan bersifat unik.';
COMMENT ON COLUMN public.mahasiswa.nama IS 'Nama lengkap mahasiswa.';
COMMENT ON COLUMN public.mahasiswa.email IS 'Alamat email kampus mahasiswa dan harus sesuai dengan NIM.';
COMMENT ON COLUMN public.mahasiswa.nomor_whatsapp IS 'Nomor WhatsApp mahasiswa dalam format angka, jika diisi.';
COMMENT ON COLUMN public.mahasiswa.status IS 'Status keaktifan akun mahasiswa yang digunakan dalam pemeriksaan akses.';
COMMENT ON COLUMN public.mahasiswa.email_terverifikasi_pada IS 'Waktu email kampus dikonfirmasi melalui Supabase Auth.';
COMMENT ON COLUMN public.mahasiswa.dibuat_pada IS 'Waktu data mahasiswa dibuat.';
COMMENT ON COLUMN public.mahasiswa.diperbarui_pada IS 'Waktu data mahasiswa diperbarui.';

CREATE TABLE public.notifikasi (
    id_notifikasi uuid DEFAULT gen_random_uuid() NOT NULL,
    id_mahasiswa uuid NOT NULL,
    jenis character varying(32) NOT NULL,
    judul character varying(150) NOT NULL,
    isi text NOT NULL,
    data jsonb DEFAULT '{}'::jsonb NOT NULL,
    dibaca_pada timestamp with time zone,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.notifikasi IS 'Menyimpan pemberitahuan untuk mahasiswa, termasuk pesan baru, pesanan, dan perubahan status fitur.';
COMMENT ON COLUMN public.notifikasi.id_notifikasi IS 'Identitas unik notifikasi.';
COMMENT ON COLUMN public.notifikasi.id_mahasiswa IS 'Mahasiswa penerima notifikasi.';
COMMENT ON COLUMN public.notifikasi.jenis IS 'Kode jenis notifikasi untuk menentukan perilaku atau tampilan notifikasi.';
COMMENT ON COLUMN public.notifikasi.judul IS 'Judul singkat notifikasi.';
COMMENT ON COLUMN public.notifikasi.isi IS 'Isi atau ringkasan pesan notifikasi.';
COMMENT ON COLUMN public.notifikasi.data IS 'Data tambahan terstruktur dalam format JSON, misalnya ID percakapan, produk, atau pesanan.';
COMMENT ON COLUMN public.notifikasi.dibaca_pada IS 'Waktu notifikasi dibaca; NULL berarti belum dibaca.';
COMMENT ON COLUMN public.notifikasi.dibuat_pada IS 'Waktu notifikasi dibuat.';

CREATE TABLE public.pengikut_toko (
    id_mahasiswa uuid NOT NULL,
    id_toko uuid NOT NULL,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.pengikut_toko IS 'Mencatat toko yang diikuti mahasiswa. Pengguna hanya dapat mengikuti toko, bukan akun mahasiswa lain.';
COMMENT ON COLUMN public.pengikut_toko.id_mahasiswa IS 'Mahasiswa yang mengikuti toko.';
COMMENT ON COLUMN public.pengikut_toko.id_toko IS 'Toko yang diikuti oleh mahasiswa.';
COMMENT ON COLUMN public.pengikut_toko.dibuat_pada IS 'Waktu mahasiswa mulai mengikuti toko.';

CREATE TABLE public.percakapan (
    id_percakapan uuid DEFAULT gen_random_uuid() NOT NULL,
    id_produk uuid NOT NULL,
    id_pembeli uuid NOT NULL,
    id_penjual uuid NOT NULL,
    pesan_terakhir text,
    pesan_terakhir_pada timestamp with time zone,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui_pada timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.percakapan IS 'Menyimpan satu ruang percakapan antara pembeli dan penjual yang terkait dengan sebuah produk.';
COMMENT ON COLUMN public.percakapan.id_percakapan IS 'Identitas unik ruang percakapan.';
COMMENT ON COLUMN public.percakapan.id_produk IS 'Produk yang menjadi konteks percakapan.';
COMMENT ON COLUMN public.percakapan.id_pembeli IS 'Mahasiswa yang memulai percakapan sebagai pembeli.';
COMMENT ON COLUMN public.percakapan.id_penjual IS 'Mahasiswa pemilik produk yang menjadi lawan percakapan.';
COMMENT ON COLUMN public.percakapan.pesan_terakhir IS 'Ringkasan isi pesan terakhir untuk daftar percakapan.';
COMMENT ON COLUMN public.percakapan.pesan_terakhir_pada IS 'Waktu pesan terakhir dikirim.';
COMMENT ON COLUMN public.percakapan.dibuat_pada IS 'Waktu ruang percakapan dibuat.';
COMMENT ON COLUMN public.percakapan.diperbarui_pada IS 'Waktu terakhir ringkasan atau isi percakapan diperbarui.';

CREATE TABLE public.pesan (
    id_pesan uuid DEFAULT gen_random_uuid() NOT NULL,
    id_percakapan uuid NOT NULL,
    id_pengirim uuid NOT NULL,
    isi_pesan text NOT NULL,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL,
    dibaca_pada timestamp with time zone,
    dihapus_pada timestamp with time zone
);
COMMENT ON TABLE public.pesan IS 'Menyimpan isi pesan dalam percakapan, termasuk pengirim, waktu pengiriman, dan waktu pesan dibaca.';
COMMENT ON COLUMN public.pesan.id_pesan IS 'Identitas unik pesan.';
COMMENT ON COLUMN public.pesan.id_percakapan IS 'Ruang percakapan tempat pesan dikirim.';
COMMENT ON COLUMN public.pesan.id_pengirim IS 'Mahasiswa yang mengirim pesan.';
COMMENT ON COLUMN public.pesan.isi_pesan IS 'Isi teks pesan yang dikirim pengguna.';
COMMENT ON COLUMN public.pesan.dibuat_pada IS 'Waktu pesan dikirim.';
COMMENT ON COLUMN public.pesan.dibaca_pada IS 'Waktu pesan dibaca oleh peserta lain; NULL berarti belum dibaca.';
COMMENT ON COLUMN public.pesan.dihapus_pada IS 'Waktu pesan dihapus secara lunak oleh pengirim. NULL berarti pesan belum dihapus.';

CREATE TABLE public.produk (
    id_produk uuid DEFAULT gen_random_uuid() NOT NULL,
    id_mahasiswa uuid NOT NULL,
    id_kategori uuid NOT NULL,
    nama_produk character varying(150) NOT NULL,
    deskripsi text NOT NULL,
    harga numeric(12,0) NOT NULL,
    stok integer DEFAULT 1 NOT NULL,
    kondisi character varying(40) NOT NULL,
    lokasi_cod character varying(20) NOT NULL,
    status_produk character varying(16) DEFAULT 'tersedia'::character varying NOT NULL,
    jumlah_dilihat bigint DEFAULT 0 NOT NULL,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui_pada timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.produk IS 'Menyimpan informasi inti produk yang ditawarkan oleh mahasiswa pada katalog Mavora.';
COMMENT ON COLUMN public.produk.id_produk IS 'Identitas unik produk.';
COMMENT ON COLUMN public.produk.id_mahasiswa IS 'Mahasiswa pemilik atau penjual produk.';
COMMENT ON COLUMN public.produk.id_kategori IS 'Kategori yang digunakan untuk mengelompokkan produk.';
COMMENT ON COLUMN public.produk.nama_produk IS 'Nama produk yang ditampilkan pada katalog dan halaman detail.';
COMMENT ON COLUMN public.produk.deskripsi IS 'Penjelasan produk, kondisi, dan informasi lain dari penjual.';
COMMENT ON COLUMN public.produk.harga IS 'Harga produk dalam rupiah. Aturan minimum adalah Rp1.000.';
COMMENT ON COLUMN public.produk.stok IS 'Jumlah unit produk yang tersedia untuk dijual.';
COMMENT ON COLUMN public.produk.kondisi IS 'Kondisi barang, misalnya baru atau bekas.';
COMMENT ON COLUMN public.produk.lokasi_cod IS 'Pilihan lokasi serah terima atau COD yang disediakan untuk produk.';
COMMENT ON COLUMN public.produk.status_produk IS 'Status ketersediaan produk pada katalog, misalnya tersedia, terjual, atau nonaktif.';
COMMENT ON COLUMN public.produk.jumlah_dilihat IS 'Jumlah tampilan halaman produk yang tercatat.';
COMMENT ON COLUMN public.produk.dibuat_pada IS 'Waktu produk dibuat.';
COMMENT ON COLUMN public.produk.diperbarui_pada IS 'Waktu terakhir informasi produk diperbarui.';

CREATE TABLE public.profil_pengguna (
    id_mahasiswa uuid NOT NULL,
    username character varying(31) NOT NULL,
    nama_tampilan character varying(100) NOT NULL,
    bio character varying(150),
    foto_profil_path text,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui_pada timestamp with time zone DEFAULT now() NOT NULL,
    panduan_selesai boolean DEFAULT false NOT NULL
);
COMMENT ON TABLE public.profil_pengguna IS 'Menyimpan informasi profil publik tambahan milik mahasiswa, seperti nama tampilan, username, bio, dan foto profil.';
COMMENT ON COLUMN public.profil_pengguna.id_mahasiswa IS 'Pemilik profil; merujuk ke data mahasiswa.';
COMMENT ON COLUMN public.profil_pengguna.username IS 'Nama pengguna unik yang digunakan untuk identitas profil.';
COMMENT ON COLUMN public.profil_pengguna.nama_tampilan IS 'Nama yang ditampilkan pada profil dan interaksi aplikasi.';
COMMENT ON COLUMN public.profil_pengguna.bio IS 'Deskripsi singkat tentang pengguna.';
COMMENT ON COLUMN public.profil_pengguna.foto_profil_path IS 'Jalur foto profil pada bucket Supabase Storage mavora-public.';
COMMENT ON COLUMN public.profil_pengguna.dibuat_pada IS 'Waktu profil dibuat.';
COMMENT ON COLUMN public.profil_pengguna.diperbarui_pada IS 'Waktu terakhir profil diperbarui.';
COMMENT ON COLUMN public.profil_pengguna.panduan_selesai IS 'Penanda bahwa mahasiswa sudah menyelesaikan panduan pengguna saat pertama kali masuk aplikasi.';

CREATE TABLE public.riwayat_stok (
    id_riwayat_stok uuid DEFAULT gen_random_uuid() NOT NULL,
    id_produk uuid,
    id_mahasiswa uuid NOT NULL,
    jenis_perubahan character varying(20) NOT NULL,
    jumlah_perubahan integer NOT NULL,
    stok_sebelum integer NOT NULL,
    stok_sesudah integer NOT NULL,
    catatan text,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.riwayat_stok IS 'Mencatat perubahan stok produk oleh pemiliknya, termasuk jumlah sebelum dan sesudah perubahan. Tabel ini khusus untuk riwayat inventaris, bukan riwayat transaksi pembelian.';
COMMENT ON COLUMN public.riwayat_stok.id_riwayat_stok IS 'Identitas unik catatan perubahan stok.';
COMMENT ON COLUMN public.riwayat_stok.id_produk IS 'Produk yang stoknya mengalami perubahan; dapat NULL jika produk terkait sudah dihapus.';
COMMENT ON COLUMN public.riwayat_stok.id_mahasiswa IS 'Mahasiswa yang melakukan atau menjadi penanggung jawab perubahan stok.';
COMMENT ON COLUMN public.riwayat_stok.jenis_perubahan IS 'Jenis penyesuaian inventaris, yaitu penambahan stok atau penyesuaian stok.';
COMMENT ON COLUMN public.riwayat_stok.jumlah_perubahan IS 'Nilai perubahan stok; positif menambah stok dan negatif mengurangi stok.';
COMMENT ON COLUMN public.riwayat_stok.stok_sebelum IS 'Jumlah stok sebelum perubahan dilakukan.';
COMMENT ON COLUMN public.riwayat_stok.stok_sesudah IS 'Jumlah stok setelah perubahan dilakukan.';
COMMENT ON COLUMN public.riwayat_stok.catatan IS 'Keterangan tambahan mengenai perubahan stok.';
COMMENT ON COLUMN public.riwayat_stok.dibuat_pada IS 'Waktu perubahan stok dicatat.';

CREATE TABLE public.toko (
    id_toko uuid DEFAULT gen_random_uuid() NOT NULL,
    id_mahasiswa uuid NOT NULL,
    nama_toko character varying(120) NOT NULL,
    bio character varying(150),
    nomor_whatsapp character varying(20) NOT NULL,
    alamat text NOT NULL,
    foto_toko_path text,
    latitude numeric(9,6) NOT NULL,
    longitude numeric(9,6) NOT NULL,
    status character varying(16) DEFAULT 'aktif'::character varying NOT NULL,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui_pada timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.toko IS 'Menyimpan identitas dan informasi toko milik mahasiswa, termasuk kontak, alamat, koordinat, dan foto toko.';
COMMENT ON COLUMN public.toko.id_toko IS 'Identitas unik toko.';
COMMENT ON COLUMN public.toko.id_mahasiswa IS 'Mahasiswa pemilik toko; satu mahasiswa hanya memiliki satu toko.';
COMMENT ON COLUMN public.toko.nama_toko IS 'Nama toko yang ditampilkan pada daftar dan profil toko.';
COMMENT ON COLUMN public.toko.bio IS 'Deskripsi singkat toko.';
COMMENT ON COLUMN public.toko.nomor_whatsapp IS 'Nomor WhatsApp yang dapat dihubungi untuk urusan toko.';
COMMENT ON COLUMN public.toko.alamat IS 'Alamat toko atau lokasi yang digunakan sebagai informasi penjual.';
COMMENT ON COLUMN public.toko.foto_toko_path IS 'Jalur foto toko pada bucket Supabase Storage mavora-public.';
COMMENT ON COLUMN public.toko.latitude IS 'Koordinat lintang lokasi toko.';
COMMENT ON COLUMN public.toko.longitude IS 'Koordinat bujur lokasi toko.';
COMMENT ON COLUMN public.toko.status IS 'Status operasional toko, aktif atau nonaktif.';
COMMENT ON COLUMN public.toko.dibuat_pada IS 'Waktu toko dibuat.';
COMMENT ON COLUMN public.toko.diperbarui_pada IS 'Waktu terakhir informasi toko diperbarui.';

-- ============================================================
-- CONSTRAINT: PRIMARY KEY, FOREIGN KEY, UNIQUE, CHECK
-- ============================================================

ALTER TABLE ONLY public.favorit ADD CONSTRAINT favorit_id_mahasiswa_fkey FOREIGN KEY (id_mahasiswa) REFERENCES public.mahasiswa(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.favorit ADD CONSTRAINT favorit_id_produk_fkey FOREIGN KEY (id_produk) REFERENCES public.produk(id_produk) ON DELETE CASCADE;
ALTER TABLE ONLY public.favorit ADD CONSTRAINT favorit_pkey PRIMARY KEY (id_mahasiswa, id_produk);

ALTER TABLE ONLY public.gambar_produk ADD CONSTRAINT gambar_produk_id_produk_fkey FOREIGN KEY (id_produk) REFERENCES public.produk(id_produk) ON DELETE CASCADE;
ALTER TABLE ONLY public.gambar_produk ADD CONSTRAINT gambar_produk_id_produk_urutan_key UNIQUE (id_produk, urutan);
ALTER TABLE ONLY public.gambar_produk ADD CONSTRAINT gambar_produk_pkey PRIMARY KEY (id_gambar);
ALTER TABLE ONLY public.gambar_produk ADD CONSTRAINT gambar_produk_storage_path_key UNIQUE (storage_path);
ALTER TABLE ONLY public.gambar_produk ADD CONSTRAINT gambar_produk_urutan_check CHECK (urutan >= 1 AND urutan <= 5);

ALTER TABLE ONLY public.kata_terlarang ADD CONSTRAINT kata_terlarang_kata_key UNIQUE (kata);
ALTER TABLE ONLY public.kata_terlarang ADD CONSTRAINT kata_terlarang_kategori_check CHECK (kategori::text = ANY (ARRAY['penghinaan'::character varying, 'pelecehan'::character varying, 'vulgar'::character varying, 'seksual'::character varying, 'ancaman'::character varying, 'kekerasan'::character varying, 'diskriminasi'::character varying, 'umpatan'::character varying]::text[]));
ALTER TABLE ONLY public.kata_terlarang ADD CONSTRAINT kata_terlarang_pkey PRIMARY KEY (id_kata);
ALTER TABLE ONLY public.kata_terlarang ADD CONSTRAINT kata_terlarang_status_check CHECK (status::text = ANY (ARRAY['aktif'::character varying, 'nonaktif'::character varying]::text[]));
ALTER TABLE ONLY public.kata_terlarang ADD CONSTRAINT kata_terlarang_tindakan_check CHECK (tindakan::text = 'tolak'::text);

ALTER TABLE ONLY public.kategori ADD CONSTRAINT kategori_nama_kategori_key UNIQUE (nama_kategori);
ALTER TABLE ONLY public.kategori ADD CONSTRAINT kategori_pkey PRIMARY KEY (id_kategori);
ALTER TABLE ONLY public.kategori ADD CONSTRAINT kategori_slug_key UNIQUE (slug);
ALTER TABLE ONLY public.kategori ADD CONSTRAINT kategori_status_check CHECK (status::text = ANY (ARRAY['aktif'::character varying, 'nonaktif'::character varying]::text[]));

ALTER TABLE ONLY public.mahasiswa ADD CONSTRAINT cek_email_sesuai_nim CHECK (lower(email::text) = (lower(nim::text) || '@student.umrah.ac.id'::text));
ALTER TABLE ONLY public.mahasiswa ADD CONSTRAINT cek_nim_10_digit CHECK (nim::text ~ '^[0-9]{10}$'::text);
ALTER TABLE ONLY public.mahasiswa ADD CONSTRAINT cek_whatsapp_mahasiswa CHECK (nomor_whatsapp IS NULL OR nomor_whatsapp::text ~ '^[0-9]{10,15}$'::text);
ALTER TABLE ONLY public.mahasiswa ADD CONSTRAINT mahasiswa_email_key UNIQUE (email);
ALTER TABLE ONLY public.mahasiswa ADD CONSTRAINT mahasiswa_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.mahasiswa ADD CONSTRAINT mahasiswa_nim_key UNIQUE (nim);
ALTER TABLE ONLY public.mahasiswa ADD CONSTRAINT mahasiswa_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.mahasiswa ADD CONSTRAINT mahasiswa_status_check CHECK (status::text = ANY (ARRAY['menunggu_verifikasi'::character varying, 'aktif'::character varying, 'ditangguhkan'::character varying, 'diblokir'::character varying]::text[]));

ALTER TABLE ONLY public.notifikasi ADD CONSTRAINT notifikasi_id_mahasiswa_fkey FOREIGN KEY (id_mahasiswa) REFERENCES public.mahasiswa(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.notifikasi ADD CONSTRAINT notifikasi_jenis_check CHECK (jenis::text = ANY (ARRAY['pesan_baru'::character varying, 'pesanan_baru'::character varying, 'status_pesanan'::character varying, 'sistem'::character varying]::text[]));
ALTER TABLE ONLY public.notifikasi ADD CONSTRAINT notifikasi_pkey PRIMARY KEY (id_notifikasi);

ALTER TABLE ONLY public.pengikut_toko ADD CONSTRAINT pengikut_toko_id_mahasiswa_fkey FOREIGN KEY (id_mahasiswa) REFERENCES public.mahasiswa(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.pengikut_toko ADD CONSTRAINT pengikut_toko_id_toko_fkey FOREIGN KEY (id_toko) REFERENCES public.toko(id_toko) ON DELETE CASCADE;
ALTER TABLE ONLY public.pengikut_toko ADD CONSTRAINT pengikut_toko_pkey PRIMARY KEY (id_mahasiswa, id_toko);

ALTER TABLE ONLY public.percakapan ADD CONSTRAINT cek_pihak_percakapan CHECK (id_pembeli <> id_penjual);
ALTER TABLE ONLY public.percakapan ADD CONSTRAINT percakapan_id_pembeli_fkey FOREIGN KEY (id_pembeli) REFERENCES public.mahasiswa(id) ON DELETE RESTRICT;
ALTER TABLE ONLY public.percakapan ADD CONSTRAINT percakapan_id_pembeli_id_produk_key UNIQUE (id_pembeli, id_produk);
ALTER TABLE ONLY public.percakapan ADD CONSTRAINT percakapan_id_penjual_fkey FOREIGN KEY (id_penjual) REFERENCES public.mahasiswa(id) ON DELETE RESTRICT;
ALTER TABLE ONLY public.percakapan ADD CONSTRAINT percakapan_id_produk_fkey FOREIGN KEY (id_produk) REFERENCES public.produk(id_produk) ON DELETE RESTRICT;
ALTER TABLE ONLY public.percakapan ADD CONSTRAINT percakapan_pkey PRIMARY KEY (id_percakapan);

ALTER TABLE ONLY public.pesan ADD CONSTRAINT pesan_id_pengirim_fkey FOREIGN KEY (id_pengirim) REFERENCES public.mahasiswa(id) ON DELETE RESTRICT;
ALTER TABLE ONLY public.pesan ADD CONSTRAINT pesan_id_percakapan_fkey FOREIGN KEY (id_percakapan) REFERENCES public.percakapan(id_percakapan) ON DELETE CASCADE;
ALTER TABLE ONLY public.pesan ADD CONSTRAINT pesan_isi_pesan_check CHECK (char_length(TRIM(BOTH FROM isi_pesan)) >= 1 AND char_length(TRIM(BOTH FROM isi_pesan)) <= 5000);
ALTER TABLE ONLY public.pesan ADD CONSTRAINT pesan_pkey PRIMARY KEY (id_pesan);

ALTER TABLE ONLY public.produk ADD CONSTRAINT cek_deskripsi_produk CHECK (char_length(TRIM(BOTH FROM deskripsi)) >= 1 AND char_length(TRIM(BOTH FROM deskripsi)) <= 1000);
ALTER TABLE ONLY public.produk ADD CONSTRAINT cek_harga_produk_minimum CHECK (harga >= 1000::numeric);
ALTER TABLE ONLY public.produk ADD CONSTRAINT cek_status_produk CHECK (status_produk::text = ANY (ARRAY['tersedia'::character varying, 'terjual'::character varying, 'nonaktif'::character varying]::text[]));
ALTER TABLE ONLY public.produk ADD CONSTRAINT produk_id_kategori_fkey FOREIGN KEY (id_kategori) REFERENCES public.kategori(id_kategori) ON DELETE RESTRICT;
ALTER TABLE ONLY public.produk ADD CONSTRAINT produk_id_mahasiswa_fkey FOREIGN KEY (id_mahasiswa) REFERENCES public.mahasiswa(id) ON DELETE RESTRICT;
ALTER TABLE ONLY public.produk ADD CONSTRAINT produk_jumlah_dilihat_check CHECK (jumlah_dilihat >= 0);
ALTER TABLE ONLY public.produk ADD CONSTRAINT produk_kondisi_check CHECK (kondisi::text = ANY (ARRAY['baru'::character varying::text, 'bekas'::character varying::text, 'bekas_seperti_baru'::character varying::text, 'bekas_kondisi_baik'::character varying::text, 'bekas_mulus'::character varying::text, 'tidak_memiliki_kondisi'::character varying::text]));
ALTER TABLE ONLY public.produk ADD CONSTRAINT produk_lokasi_cod_check CHECK (lokasi_cod::text = ANY (ARRAY['dompak'::character varying, 'senggarang'::character varying, 'dirumah'::character varying]::text[]));
ALTER TABLE ONLY public.produk ADD CONSTRAINT produk_nama_produk_check CHECK (char_length(TRIM(BOTH FROM nama_produk)) > 0);
ALTER TABLE ONLY public.produk ADD CONSTRAINT produk_pkey PRIMARY KEY (id_produk);
ALTER TABLE ONLY public.produk ADD CONSTRAINT produk_stok_check CHECK (stok >= 0);

ALTER TABLE ONLY public.profil_pengguna ADD CONSTRAINT cek_username_format CHECK (username::text ~ '^@?[A-Za-z0-9_.]{3,30}$'::text);
ALTER TABLE ONLY public.profil_pengguna ADD CONSTRAINT profil_pengguna_id_mahasiswa_fkey FOREIGN KEY (id_mahasiswa) REFERENCES public.mahasiswa(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.profil_pengguna ADD CONSTRAINT profil_pengguna_pkey PRIMARY KEY (id_mahasiswa);

ALTER TABLE ONLY public.riwayat_stok ADD CONSTRAINT riwayat_stok_id_mahasiswa_fkey FOREIGN KEY (id_mahasiswa) REFERENCES public.mahasiswa(id) ON DELETE RESTRICT;
ALTER TABLE ONLY public.riwayat_stok ADD CONSTRAINT riwayat_stok_id_produk_fkey FOREIGN KEY (id_produk) REFERENCES public.produk(id_produk) ON DELETE SET NULL;
ALTER TABLE ONLY public.riwayat_stok ADD CONSTRAINT riwayat_stok_jenis_perubahan_check CHECK (jenis_perubahan::text = ANY (ARRAY['penambahan'::character varying, 'penyesuaian'::character varying]::text[]));
ALTER TABLE ONLY public.riwayat_stok ADD CONSTRAINT riwayat_stok_jumlah_perubahan_check CHECK (jumlah_perubahan <> 0);
ALTER TABLE ONLY public.riwayat_stok ADD CONSTRAINT riwayat_stok_pkey PRIMARY KEY (id_riwayat_stok);
ALTER TABLE ONLY public.riwayat_stok ADD CONSTRAINT riwayat_stok_stok_sebelum_check CHECK (stok_sebelum >= 0);
ALTER TABLE ONLY public.riwayat_stok ADD CONSTRAINT riwayat_stok_stok_sesudah_check CHECK (stok_sesudah >= 0);

ALTER TABLE ONLY public.toko ADD CONSTRAINT cek_alamat_toko CHECK (char_length(TRIM(BOTH FROM alamat)) > 0);
ALTER TABLE ONLY public.toko ADD CONSTRAINT cek_koordinat_toko CHECK (latitude >= '-90'::integer::numeric AND latitude <= 90::numeric AND longitude >= '-180'::integer::numeric AND longitude <= 180::numeric);
ALTER TABLE ONLY public.toko ADD CONSTRAINT cek_whatsapp_toko CHECK (nomor_whatsapp::text ~ '^[0-9]{10,15}$'::text);
ALTER TABLE ONLY public.toko ADD CONSTRAINT toko_id_mahasiswa_fkey FOREIGN KEY (id_mahasiswa) REFERENCES public.mahasiswa(id) ON DELETE RESTRICT;
ALTER TABLE ONLY public.toko ADD CONSTRAINT toko_id_mahasiswa_key UNIQUE (id_mahasiswa);
ALTER TABLE ONLY public.toko ADD CONSTRAINT toko_nama_toko_check CHECK (char_length(TRIM(BOTH FROM nama_toko)) >= 5);
ALTER TABLE ONLY public.toko ADD CONSTRAINT toko_pkey PRIMARY KEY (id_toko);
ALTER TABLE ONLY public.toko ADD CONSTRAINT toko_status_check CHECK (status::text = ANY (ARRAY['aktif'::character varying, 'nonaktif'::character varying]::text[]));

-- ============================================================
-- INDEKS NON-CONSTRAINT
-- ============================================================
CREATE INDEX indeks_favorit_id_produk ON public.favorit USING btree (id_produk);
CREATE INDEX gambar_produk_produk_idx ON public.gambar_produk USING btree (id_produk, urutan);
CREATE INDEX notifikasi_user_created_idx ON public.notifikasi USING btree (id_mahasiswa, dibuat_pada DESC);
CREATE UNIQUE INDEX uq_notifikasi_pesanan_baru_once ON public.notifikasi USING btree (id_mahasiswa, ((data ->> 'id_pesanan'::text))) WHERE (((jenis)::text = 'pesanan_baru'::text) AND (data ? 'id_pesanan'::text));
CREATE INDEX pengikut_toko_id_toko_idx ON public.pengikut_toko USING btree (id_toko);
CREATE INDEX indeks_percakapan_id_produk ON public.percakapan USING btree (id_produk);
CREATE INDEX percakapan_pembeli_idx ON public.percakapan USING btree (id_pembeli, pesan_terakhir_pada DESC);
CREATE INDEX percakapan_penjual_idx ON public.percakapan USING btree (id_penjual, pesan_terakhir_pada DESC);
CREATE INDEX indeks_pesan_id_pengirim ON public.pesan USING btree (id_pengirim);
CREATE INDEX pesan_percakapan_created_idx ON public.pesan USING btree (id_percakapan, dibuat_pada);
CREATE INDEX produk_harga_idx ON public.produk USING btree (harga);
CREATE INDEX produk_nama_search_idx ON public.produk USING gin (to_tsvector('simple'::regconfig, (((COALESCE(nama_produk, ''::character varying))::text || ' '::text) || COALESCE(deskripsi, ''::text))));
CREATE INDEX produk_penjual_created_idx ON public.produk USING btree (id_mahasiswa, dibuat_pada DESC);
CREATE UNIQUE INDEX profil_pengguna_username_lower_uq ON public.profil_pengguna USING btree (lower(regexp_replace((username)::text, '^@'::text, ''::text)));
CREATE INDEX indeks_riwayat_stok_id_mahasiswa ON public.riwayat_stok USING btree (id_mahasiswa);
CREATE INDEX riwayat_stok_produk_created_idx ON public.riwayat_stok USING btree (id_produk, dibuat_pada DESC);
CREATE INDEX indeks_toko_nama_toko_pencarian ON public.toko USING btree (lower((nama_toko)::text) text_pattern_ops);
