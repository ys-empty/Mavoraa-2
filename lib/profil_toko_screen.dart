
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geocoding/geocoding.dart';
import 'package:latlong2/latlong.dart';

import 'pilih_lokasi_screen.dart';
import 'core/mavora_image.dart';

const Color profilBlue = Color(0xFF0875E8);
const Color profilLightBlue = Color(0xFFDCEEFF);

class ProfilTokoScreen extends StatefulWidget {
  final Map<String, dynamic>? initialData;

  const ProfilTokoScreen({super.key, this.initialData});

  @override
  State<ProfilTokoScreen> createState() => _ProfilTokoScreenState();
}

class _ProfilTokoScreenState extends State<ProfilTokoScreen> {
  final formKey = GlobalKey<FormState>();
  final picker = ImagePicker();
  final Geocoding geocoding = Geocoding();

  late final TextEditingController namaTokoController;
  late final TextEditingController bioController;
  late final TextEditingController whatsappController;
  late final TextEditingController alamatController;

  File? fotoToko;
  String? fotoTokoUrl;
  String fotoTokoStoragePath = '';
  LatLng? titikLokasi;
  bool loadingAlamat = false;

  @override
  void initState() {
    super.initState();
    final data = widget.initialData ?? {};
    namaTokoController = TextEditingController(text: data['namaToko']?.toString() ?? '');
    bioController = TextEditingController(text: data['bio']?.toString() ?? '');
    whatsappController = TextEditingController(text: data['whatsapp']?.toString() ?? '');
    alamatController = TextEditingController(text: data['alamat']?.toString() ?? '');
    final foto = data['fotoToko']?.toString() ?? '';
    fotoTokoStoragePath = data['fotoTokoPath']?.toString() ?? '';
    if (foto.startsWith('http://') || foto.startsWith('https://')) {
      fotoTokoUrl = foto;
    } else if (foto.isNotEmpty) {
      fotoToko = File(foto);
    }
    final lat = data['latitude'];
    final lon = data['longitude'];
    if (lat is num && lon is num) titikLokasi = LatLng(lat.toDouble(), lon.toDouble());
  }

  Future<void> pilihFoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Pilih dari Galeri'),
              onTap: () =>
                  Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Ambil dari Kamera'),
              onTap: () =>
                  Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    try {
      final image = await picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1000,
      );

      if (image != null && mounted) {
        setState(() {
          fotoToko = File(image.path);
        });
      }
    } catch (e) {
      tampilkanPesan('Gagal mengambil foto.');
    }
  }

  Future<void> pilihAlamat() async {
    final result = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => const PilihLokasiScreen(),
      ),
    );

    if (result == null || !mounted) return;

    setState(() {
      titikLokasi = result;
      loadingAlamat = true;
      alamatController.text = 'Mengambil alamat...';
    });

    try {
      final placemarks =
          await geocoding.placemarkFromCoordinates(
        result.latitude,
        result.longitude,
      );

      if (placemarks.isNotEmpty) {
        final place = placemarks.first;

        final bagianAlamat = [
          place.street,
          place.subLocality,
          place.locality,
          place.subAdministrativeArea,
          place.administrativeArea,
          place.postalCode,
          place.country,
        ].where((item) => item != null && item.trim().isNotEmpty)
            .toSet()
            .toList();

        if (bagianAlamat.isNotEmpty) {
          alamatController.text = bagianAlamat.join(', ');
        } else {
          alamatController.text =
              '${result.latitude}, ${result.longitude}';
        }
      } else {
        alamatController.text =
            '${result.latitude}, ${result.longitude}';
      }
    } catch (e) {
      alamatController.text =
          '${result.latitude}, ${result.longitude}';
      tampilkanPesan(
        'Alamat tidak ditemukan. Titik koordinat tetap tersimpan.',
      );
    } finally {
      if (mounted) {
        setState(() => loadingAlamat = false);
      }
    }
  }

  void tampilkanPesan(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan)),
    );
  }

  void simpanProfil() {
  if (!formKey.currentState!.validate()) return;

  if (titikLokasi == null || alamatController.text.isEmpty) {
    tampilkanPesan('Silakan pilih alamat toko melalui peta.');
    return;
  }

  final dataProfil = <String, dynamic>{
    'namaToko': namaTokoController.text.trim(),
    'bio': bioController.text.trim(),
    'whatsapp': whatsappController.text.trim(),
    'alamat': alamatController.text.trim(),
    'fotoToko': fotoToko?.path ?? fotoTokoUrl ?? '',
    'fotoTokoPath': fotoTokoStoragePath,
    'latitude': titikLokasi!.latitude,
    'longitude': titikLokasi!.longitude,
  };

  Navigator.pop(context, dataProfil);
}

  @override
  void dispose() {
    namaTokoController.dispose();
    bioController.dispose();
    whatsappController.dispose();
    alamatController.dispose();
    super.dispose();
  }

  InputDecoration dekorasi(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: profilBlue),
      filled: true,
      fillColor: profilLightBlue.withValues(alpha: 0.55),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: profilBlue,
          width: 1.4,
        ),
      ),
    );
  }

  Widget label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9, top: 18),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }

  Widget kolom({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboard = TextInputType.text,
    int maxLines = 1,
    int? maxLength,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: maxLines,
      maxLength: maxLength,
      decoration: dekorasi(hint, icon),
      validator: validator ??
          (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Bagian ini wajib diisi';
            }
            return null;
          },
    );
  }

  Widget kartuJudul(
    IconData icon,
    String judul,
    String keterangan,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: profilLightBlue,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: profilBlue, size: 25),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                judul,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                keterangan,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        title: const Text(
          'Lengkapi Profil Toko',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
          children: [
            const Text(
              'Buat identitas tokomu di MAVORA',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Lengkapi informasi berikut agar mahasiswa lain '
              'lebih mudah mengenali tokomu.',
              style: TextStyle(
                color: Colors.grey,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 22),

            // FOTO PROFIL TOKO
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: pilihFoto,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 57,
                          backgroundColor: profilLightBlue,
                          backgroundImage: fotoToko != null
                              ? FileImage(fotoToko!)
                              : ((fotoTokoUrl ?? '').isNotEmpty
                                  ? mavoraImageProvider(fotoTokoUrl!)
                                  : null),
                          child: fotoToko == null && (fotoTokoUrl ?? '').isEmpty
                              ? const Icon(
                                  Icons.storefront,
                                  size: 48,
                                  color: profilBlue,
                                )
                              : null,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(9),
                            decoration: const BoxDecoration(
                              color: profilBlue,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              color: Colors.white,
                              size: 19,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    fotoToko == null && (fotoTokoUrl ?? '').isEmpty
                        ? 'Tambahkan Foto Toko (Opsional)'
                        : 'Ganti Foto Toko',
                    style: const TextStyle(
                      color: profilBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // PROFIL TOKO
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  kartuJudul(
                    Icons.store_outlined,
                    'Profil Toko',
                    'Informasi yang terlihat oleh pembeli',
                  ),

                  label('Nama Toko'),
                  kolom(
                    controller: namaTokoController,
                    hint: 'Contoh: MahaStore',
                    icon: Icons.store_outlined,
                    validator: (value) {
                      if (value == null || value.trim().length < 5) {
                        return 'Nama toko minimal 5 karakter';
                      }
                      return null;
                    },
                  ),

                  label('Alamat Lengkap Toko'),
                  TextFormField(
                    controller: alamatController,
                    readOnly: true,
                    maxLines: 3,
                    onTap: pilihAlamat,
                    decoration: dekorasi(
                      'Pilih alamat toko melalui peta',
                      Icons.location_on_outlined,
                    ).copyWith(
                      suffixIcon: IconButton(
                        onPressed: pilihAlamat,
                        icon: const Icon(
                          Icons.map_outlined,
                          color: profilBlue,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Alamat toko wajib dipilih';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 10),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: loadingAlamat ? null : pilihAlamat,
                      icon: const Icon(Icons.map_outlined),
                      label: Text(
                        loadingAlamat
                            ? 'Mengambil alamat...'
                            : 'Pilih Alamat di Peta',
                      ),
                    ),
                  ),

                  if (titikLokasi != null)
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F7ED),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Colors.green,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Titik lokasi berhasil dipilih',
                            style: TextStyle(
                              color: Colors.green,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),

                  label('Bio Toko (Opsional)'),
                  kolom(
                    controller: bioController,
                    hint: 'Ceritakan sedikit tentang tokomu...',
                    icon: Icons.description_outlined,
                    maxLines: 4,
                    maxLength: 150,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // AKUN DAN KONTAK
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  kartuJudul(
                    Icons.lock_outline,
                    'Akun & Kontak',
                    'Informasi akun dan kontak penjual',
                  ),

                  label('Nomor WhatsApp *Wajib'),
                  kolom(
                    controller: whatsappController,
                    hint: 'Contoh: 081234567890',
                    icon: Icons.phone_android,
                    keyboard: TextInputType.phone,
                    validator: (value) {
                      if (value == null ||
                          !RegExp(r'^[0-9]{10,15}$')
                              .hasMatch(value.trim())) {
                        return 'Masukkan nomor WhatsApp yang valid';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: profilLightBlue,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: profilBlue),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Pastikan informasi toko dan nomor WhatsApp '
                      'benar agar mahasiswa lain dapat mengenalimu '
                      'dan menghubungimu.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            SizedBox(
              height: 55,
              child: ElevatedButton(
                onPressed: simpanProfil,
                style: ElevatedButton.styleFrom(
                  backgroundColor: profilBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Simpan Profil Toko',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
