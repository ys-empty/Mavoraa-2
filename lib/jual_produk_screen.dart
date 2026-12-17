import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';

import 'services/mavora_data_service.dart';
import 'core/product_policy.dart';

const Color jualBlue = Color(0xFF0875E8);
const Color jualLightBlue = Color(0xFFDCEEFF);

class JualProdukScreen extends StatefulWidget {
  final Future<Map<String, dynamic>> Function(Map<String, dynamic>, List<File>)
  onProductPosted;

  const JualProdukScreen({super.key, required this.onProductPosted});

  @override
  State<JualProdukScreen> createState() => _JualProdukScreenState();
}

class _JualProdukScreenState extends State<JualProdukScreen> {
  final formKey = GlobalKey<FormState>();
  final picker = ImagePicker();
  final cropper = ImageCropper();

  final namaController = TextEditingController();
  final hargaController = TextEditingController();
  final deskripsiController = TextEditingController();

  final List<File> selectedImages = [];

  String? selectedCategory;
  String? selectedCondition;
  String? selectedLocation;
  bool isSaving = false;
  bool isLoadingCategories = true;

  List<String> categories = [
    'Elektronik',
    'Fashion',
    'Kecantikan',
    'Kesehatan',
    'Makanan & Minuman',
    'Buku & Alat Tulis',
    'Perlengkapan Kuliah',
    'Sewa Rumah & Kost',
    'Hobi & Koleksi',
    'Olahraga',
    'Otomotif',
    'Jasa',
    'Lainnya',
  ];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final rows = await MavoraDataService().loadCategories();
      if (!mounted || rows.isEmpty) return;
      setState(() {
        categories = rows
            .map((row) => row['nama_kategori'].toString())
            .toList();
        if (selectedCategory != null &&
            !categories.contains(selectedCategory)) {
          selectedCategory = null;
        }
      });
    } catch (error) {
      if (mounted) {
        tampilkanPesan('Kategori belum dapat dimuat. Silakan coba kembali.');
      }
    } finally {
      if (mounted) setState(() => isLoadingCategories = false);
    }
  }

  final List<String> conditions = [
    'Baru',
    'Bekas',
    'Bekas Seperti Baru',
    'Bekas Kondisi Baik',
    'Bekas Mulus',
    'Tidak Memiliki Kondisi',
  ];

  Future<void> pilihSumberFoto() async {
    if (selectedImages.length >= 5) {
      tampilkanPesan('Maksimal 5 foto produk.');
      return;
    }

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari Galeri'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Ambil dari Kamera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    try {
      final image = await picker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 2000,
      );

      if (image == null || !mounted) return;

      await cropFoto(File(image.path));
    } catch (e) {
      tampilkanPesan('Gagal mengambil foto. Coba lagi.');
    }
  }

  Future<void> cropFoto(File imageFile) async {
    try {
      final croppedFile = await cropper.cropImage(
        sourcePath: imageFile.path,
        maxWidth: 1200,
        maxHeight: 1200,
        compressQuality: 85,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Sesuaikan Foto Produk',
            toolbarColor: jualBlue,
            toolbarWidgetColor: Colors.white,
            backgroundColor: Colors.white,
            activeControlsWidgetColor: jualBlue,
            cropFrameColor: jualBlue,
            cropGridColor: Colors.white,
            lockAspectRatio: false,
            hideBottomControls: false,
            aspectRatioPresets: [
              CropAspectRatioPreset.original,
              CropAspectRatioPreset.square,
              CropAspectRatioPreset.ratio4x3,
              CropAspectRatioPreset.ratio16x9,
            ],
          ),
          IOSUiSettings(
            title: 'Sesuaikan Foto Produk',
            aspectRatioPresets: [
              CropAspectRatioPreset.original,
              CropAspectRatioPreset.square,
              CropAspectRatioPreset.ratio4x3,
              CropAspectRatioPreset.ratio16x9,
            ],
          ),
        ],
      );

      if (croppedFile == null || !mounted) return;

      setState(() {
        selectedImages.add(File(croppedFile.path));
      });
    } catch (e) {
      tampilkanPesan('Gagal memotong foto.');
    }
  }

  void hapusFoto(int index) {
    setState(() {
      selectedImages.removeAt(index);
    });
  }

  void tampilkanPesan(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  Future<void> postingProduk() async {
    if (isSaving || !formKey.currentState!.validate()) return;

    if (selectedImages.isEmpty) {
      tampilkanPesan('Tambahkan minimal satu foto produk.');
      return;
    }

    if (selectedCategory == null ||
        selectedCondition == null ||
        selectedLocation == null) {
      tampilkanPesan('Lengkapi kategori, kondisi, dan lokasi COD.');
      return;
    }

    final hargaAngka =
        int.tryParse(hargaController.text.replaceAll('.', '').trim()) ?? 0;
    if (!ProductPolicy.isPriceAllowed(hargaAngka)) {
      tampilkanPesan('Harga minimal produk adalah Rp1.000.');
      return;
    }
    final kataTerlarang = ProductPolicy.prohibitedTermIn(
      namaController.text,
      deskripsiController.text,
    );

    if (kataTerlarang != null) {
      tampilkanPesan(
        'Produk tidak dapat diposting karena deskripsinya mengandung kata-kata yang tidak pantas. Silakan gunakan bahasa yang sopan.',
      );
      return;
    }

    final product = <String, dynamic>{
      'name': namaController.text.trim(),
      'price': 'Rp${hargaController.text.trim()}',
      'category': selectedCategory!,
      'condition': selectedCondition!,
      'region': selectedLocation!,
      'description': deskripsiController.text.trim(),
      'seller': 'Mahasiswa UMRAH',
      'status': 'Tersedia',
      'images': selectedImages.map((image) => image.path).toList(),
      'views': 0,
      'icon': Icons.shopping_bag,
      'color': jualLightBlue,
    };

    setState(() => isSaving = true);
    try {
      await widget.onProductPosted(product, List<File>.from(selectedImages));
      if (!mounted) return;
      tampilkanPesan('Produk berhasil disimpan.');
      namaController.clear();
      hargaController.clear();
      deskripsiController.clear();
      setState(() {
        selectedImages.clear();
        selectedCategory = null;
        selectedCondition = null;
        selectedLocation = null;
      });
    } catch (error) {
      debugPrint('MAVORA gagal menyimpan produk: $error');

      if (mounted) {
        tampilkanPesan(
          'Produk belum berhasil disimpan. Periksa koneksi internet dan coba kembali.',
        );
      }
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  @override
  void dispose() {
    namaController.dispose();
    hargaController.dispose();
    deskripsiController.dispose();
    super.dispose();
  }

  InputDecoration dekorasi({required String hint, required IconData icon}) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: jualBlue),
      filled: true,
      fillColor: jualLightBlue.withValues(alpha: 0.55),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: jualBlue, width: 1.4),
      ),
    );
  }

  Widget label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9, top: 20),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
      ),
    );
  }

  Widget dropdown({
    required String hint,
    required IconData icon,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: dekorasi(hint: hint, icon: icon),
      items: items.map((item) {
        return DropdownMenuItem(
          value: item,
          child: Text(
            item,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13),
          ),
        );
      }).toList(),
      onChanged: onChanged,
      validator: (value) => value == null ? 'Pilihan wajib diisi' : null,
    );
  }

  Widget fotoProduk(int index) {
    if (index < selectedImages.length) {
      return Stack(
        children: [
          Container(
            width: 112,
            height: 112,
            margin: const EdgeInsets.only(right: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              image: DecorationImage(
                image: FileImage(selectedImages[index]),
                fit: BoxFit.cover,
              ),
            ),
          ),
          Positioned(
            right: 15,
            top: 5,
            child: GestureDetector(
              onTap: () => hapusFoto(index),
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, color: Colors.white, size: 17),
              ),
            ),
          ),
          if (index == 0)
            Positioned(
              left: 5,
              bottom: 5,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: jualBlue,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Utama',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      );
    }

    return GestureDetector(
      onTap: pilihSumberFoto,
      child: Container(
        width: 112,
        height: 112,
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(
          color: jualLightBlue.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: jualBlue.withValues(alpha: 0.4),
            style: BorderStyle.solid,
          ),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo_outlined, color: jualBlue, size: 30),
            SizedBox(height: 8),
            Text(
              'Tambah Foto',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: jualBlue,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget pilihanLokasi(String lokasi) {
    final selected = selectedLocation == lokasi;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => selectedLocation = lokasi);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 15),
          decoration: BoxDecoration(
            color: selected ? jualBlue : jualLightBlue.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected ? jualBlue : Colors.grey.shade300,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.location_city,
                color: selected ? Colors.white : jualBlue,
                size: 19,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  lokasi,
                  style: TextStyle(
                    color: selected ? Colors.white : jualBlue,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Tambah Produk',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
          children: [
            Row(
              children: [
                const Text(
                  'Foto Produk',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 6),
                Text(
                  '(${selectedImages.length}/5 foto)',
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 12),

            SizedBox(
              height: 118,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  ...List.generate(
                    selectedImages.length,
                    (index) => fotoProduk(index),
                  ),
                  if (selectedImages.length < 5)
                    fotoProduk(selectedImages.length),
                ],
              ),
            ),

            label('Nama Produk *'),
            TextFormField(
              controller: namaController,
              decoration: dekorasi(
                hint: 'Contoh: Headphone Bluetooth',
                icon: Icons.sell_outlined,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama produk wajib diisi';
                }
                return null;
              },
            ),

            label('Harga Produk *'),
            TextFormField(
              controller: hargaController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                RupiahInputFormatter(),
              ],
              decoration: dekorasi(
                hint: '1.000',
                icon: Icons.payments_outlined,
              ),
              validator: (value) {
                final angka = value?.replaceAll('.', '').trim() ?? '';

                if (angka.isEmpty) {
                  return 'Harga wajib diisi';
                }

                if (int.tryParse(angka) == null || int.parse(angka) < 1000) {
                  return 'Harga minimal Rp1.000';
                }

                return null;
              },
            ),

            label('Kategori Produk *'),
            dropdown(
              hint: isLoadingCategories
                  ? 'Memuat kategori...'
                  : 'Pilih kategori',
              icon: Icons.category_outlined,
              value: selectedCategory,
              items: categories,
              onChanged: (value) {
                setState(() => selectedCategory = value);
              },
            ),

            label('Kondisi Barang *'),
            dropdown(
              hint: 'Pilih kondisi barang',
              icon: Icons.layers_outlined,
              value: selectedCondition,
              items: conditions,
              onChanged: (value) {
                setState(() => selectedCondition = value);
              },
            ),

            label('Lokasi COD *'),
            const Text(
              'Pilih lokasi pertemuan dengan pembeli.',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                pilihanLokasi('Dompak'),
                const SizedBox(width: 12),
                pilihanLokasi('Senggarang'),
              ],
            ),

            if (selectedLocation == null)
              const Padding(
                padding: EdgeInsets.only(top: 7),
                child: Text(
                  'Lokasi COD wajib dipilih.',
                  style: TextStyle(color: Colors.red, fontSize: 12),
                ),
              ),

            label('Deskripsi Produk *'),
            TextFormField(
              controller: deskripsiController,
              maxLines: 7,
              minLines: 5,
              maxLength: 1000,
              decoration: dekorasi(
                hint:
                    'Jelaskan produkmu selengkap mungkin:\n\n'
                    '• Spesifikasi (merek, ukuran, bahan, dll.)\n'
                    '• Kelebihan produk\n'
                    '• Kekurangan (jika ada)\n'
                    '• Minus atau kerusakan (jika ada)\n'
                    '• Kondisi barang secara detail',
                icon: Icons.description_outlined,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Deskripsi produk wajib diisi';
                }
                return null;
              },
            ),

            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: jualLightBlue.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: jualBlue),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Transaksi MAVORA dilakukan secara COD '
                      'sesama mahasiswa UMRAH. Pastikan informasi '
                      'produk ditulis dengan jujur dan jelas.',
                      style: TextStyle(fontSize: 12, height: 1.5),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            SizedBox(
              height: 55,
              child: ElevatedButton(
                onPressed: isSaving ? null : postingProduk,
                style: ElevatedButton.styleFrom(
                  backgroundColor: jualBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: Text(
                  isSaving ? 'Menyimpan...' : 'Posting',
                  style: const TextStyle(
                    fontSize: 17,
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

class RupiahInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final number = int.parse(digits);
    final formatted = number.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
