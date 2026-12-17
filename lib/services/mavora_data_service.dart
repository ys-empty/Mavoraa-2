import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/mavora_supabase.dart';
import '../core/product_policy.dart';

/// Akses data marketplace Mavora.
/// Semua operasi berjalan sebagai pengguna yang sedang login sehingga RLS
/// tetap menjadi lapisan otorisasi utama.
class MavoraDataService {
  SupabaseClient get _client => MavoraSupabase.client;

  String get currentUserId => userId;

  String get userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw AuthException('Sesi login tidak ditemukan.');
    return id;
  }

  static const String bucket = 'mavora-public';

  String _publicUrl(String? path) {
    if (path == null || path.trim().isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return _client.storage.from(bucket).getPublicUrl(path);
  }

  String _mimeType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  String _filename(String path) {
    final leaf = path.split(RegExp(r'[/\\]')).last;
    final cleaned = leaf.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return cleaned.isEmpty
        ? 'image_${DateTime.now().microsecondsSinceEpoch}.jpg'
        : cleaned;
  }

  String _rupiah(dynamic value) {
    final amount = (value as num?)?.round() ?? 0;
    final digits = amount.toString();
    final formatted = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'Rp$formatted';
  }

  String _conditionLabel(String value) {
    switch (value) {
      case 'baru':
        return 'Baru';
      case 'bekas':
        return 'Bekas';
      case 'bekas_seperti_baru':
        return 'Bekas Seperti Baru';
      case 'bekas_kondisi_baik':
        return 'Bekas Kondisi Baik';
      case 'bekas_mulus':
        return 'Bekas Mulus';
      case 'tidak_memiliki_kondisi':
        return 'Tidak Memiliki Kondisi';
      default:
        return value;
    }
  }

  String _conditionValue(String value) {
    switch (value.toLowerCase().trim()) {
      case 'baru':
        return 'baru';
      case 'bekas':
        return 'bekas';
      case 'bekas seperti baru':
        return 'bekas_seperti_baru';
      case 'bekas kondisi baik':
        return 'bekas_kondisi_baik';
      case 'bekas mulus':
        return 'bekas_mulus';
      case 'tidak memiliki kondisi':
        return 'tidak_memiliki_kondisi';
      default:
        return 'bekas';
    }
  }

  String _regionValue(String value) {
    switch (value.toLowerCase().trim()) {
      case 'dompak':
        return 'dompak';
      case 'senggarang':
        return 'senggarang';
      case 'di rumah':
      case 'dirumah':
        return 'dirumah';
      default:
        return 'dompak';
    }
  }

  String _regionLabel(String value) {
    switch (value) {
      case 'dompak':
        return 'Dompak';
      case 'senggarang':
        return 'Senggarang';
      case 'dirumah':
        return 'Di Rumah';
      default:
        return value;
    }
  }

  Future<Map<String, dynamic>> loadAccountBundle() async {
    final uid = userId;
    final results = await Future.wait([
      _client.from('mahasiswa').select().eq('id', uid).maybeSingle(),
      _client
          .from('profil_pengguna')
          .select()
          .eq('id_mahasiswa', uid)
          .maybeSingle(),
      _client.from('toko').select().eq('id_mahasiswa', uid).maybeSingle(),
    ]);

    final student = results[0] ?? <String, dynamic>{};
    final profile = results[1] ?? <String, dynamic>{};
    final shop = results[2] ?? <String, dynamic>{};
    return {
      'student': student,
      'profile': profile,
      'shop': shop,
      'sellerProfile': shop.isEmpty
          ? null
          : {
              'idToko': shop['id_toko'],
              'namaToko': shop['nama_toko'] ?? '',
              'bio': shop['bio'] ?? '',
              'whatsapp': shop['nomor_whatsapp'] ?? '',
              'alamat': shop['alamat'] ?? '',
              'fotoToko': _publicUrl(shop['foto_toko_path']?.toString()),
              'fotoTokoPath': shop['foto_toko_path'],
              'latitude': shop['latitude'],
              'longitude': shop['longitude'],
              'username': profile['username'] ?? '',
            },
      'profileData': {
        'nama': student['nama'] ?? '',
        'nim': student['nim'] ?? '',
        'email': student['email'] ?? '',
        'whatsapp': student['nomor_whatsapp'] ?? '',
        'username': profile['username'] ?? '',
        'bio': profile['bio'] ?? '',
        'fotoProfilPath': profile['foto_profil_path'] ?? '',
        'fotoProfil': _publicUrl(profile['foto_profil_path']?.toString()),
        'bergabung': student['dibuat_pada'],
      },
    };
  }

  Future<List<Map<String, dynamic>>> loadStoreDirectory() async {
    final rows = await _client
        .from('toko')
        .select(
          'id_toko,id_mahasiswa,nama_toko,bio,nomor_whatsapp,alamat,foto_toko_path,status',
        )
        .eq('status', 'aktif')
        .order('nama_toko');

    final stores = List<Map<String, dynamic>>.from(rows);

    return stores
        .map(
          (store) => {
            ...store,
            'fotoToko': _publicUrl(store['foto_toko_path']?.toString()),
          },
        )
        .toList();
  }

  Future<Map<String, dynamic>> loadPublicStoreProfile(String storeId) async {
    final store = await _client
        .from('toko')
        .select(
          'id_toko,id_mahasiswa,nama_toko,bio,nomor_whatsapp,alamat,foto_toko_path,status',
        )
        .eq('id_toko', storeId)
        .single();

    final ownerId = store['id_mahasiswa'].toString();

    // Gunakan view profil penjual yang memang dapat dibaca melalui RLS.
    // Jangan membaca tabel mahasiswa milik pengguna lain secara langsung.
    final sellerProfile = await _client
        .from('view_profil_penjual')
        .select('username,nama_tampilan')
        .eq('id_mahasiswa', ownerId)
        .maybeSingle();

    final catalog = await loadCatalogProducts();

    final sellerProducts = catalog
        .where(
          (product) =>
              product['id_mahasiswa']?.toString() == ownerId &&
              product['status_produk'] == 'tersedia',
        )
        .toList();

    return {
      ...store,
      'fotoToko': _publicUrl(store['foto_toko_path']?.toString()),
      'username': sellerProfile?['username'] ?? '',
      'namaPenjual': sellerProfile?['nama_tampilan'] ?? '',
      'isOwner': ownerId == userId,
      'products': sellerProducts,
    };
  }

  Future<List<Map<String, dynamic>>> loadCategories() async {
    final rows = await _client
        .from('kategori')
        .select('id_kategori,nama_kategori,slug,urutan')
        .eq('status', 'aktif')
        .order('urutan');
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> _loadImages(
    List<String> productIds,
  ) async {
    if (productIds.isEmpty) return [];
    final rows = await _client
        .from('gambar_produk')
        .select('id_produk,storage_path,urutan')
        .inFilter('id_produk', productIds)
        .order('urutan');
    return List<Map<String, dynamic>>.from(rows);
  }

  Map<String, List<Map<String, dynamic>>> _groupImages(
    List<Map<String, dynamic>> rows,
  ) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final row in rows) {
      final key = row['id_produk'].toString();
      grouped.putIfAbsent(key, () => []).add(row);
    }
    return grouped;
  }

  Map<String, dynamic> _mapProduct(
    Map<String, dynamic> row,
    List<Map<String, dynamic>> imageRows, {
    Map<String, dynamic>? sellerFallback,
  }) {
    final paths = imageRows.map((e) => e['storage_path'].toString()).toList();
    final id = row['id_produk'].toString();
    final category = row['nama_kategori'] ?? row['category_name'] ?? 'Lainnya';
    final productStatus = (row['status_produk'] ?? 'tersedia').toString();
    final storePhoto =
        row['foto_toko_path']?.toString() ??
        sellerFallback?['fotoTokoPath']?.toString() ??
        '';
    final profilePhoto = row['foto_profil_path']?.toString() ?? '';
    return {
      'id': id,
      'id_produk': id,
      'id_mahasiswa': row['id_mahasiswa'],
      'id_toko': row['id_toko'],
      'id_kategori': row['id_kategori'],
      'name': row['nama_produk'] ?? '',
      'price': _rupiah(row['harga']),
      'priceValue': (row['harga'] as num?)?.toDouble() ?? 0,
      'category': category,
      'condition': _conditionLabel((row['kondisi'] ?? '').toString()),
      'region': _regionLabel((row['lokasi_cod'] ?? '').toString()),
      'description': row['deskripsi'] ?? '',
      'seller':
          row['nama_toko'] ??
          row['nama_penjual'] ??
          sellerFallback?['namaToko'] ??
          'Mahasiswa UMRAH',
      'sellerUsername':
          row['username_penjual'] ?? sellerFallback?['username'] ?? '',
      'sellerBio': row['bio_penjual'] ?? sellerFallback?['bio'] ?? '',
      'sellerWhatsapp':
          row['whatsapp_penjual'] ?? sellerFallback?['whatsapp'] ?? '',
      'sellerAddress': row['alamat_toko'] ?? sellerFallback?['alamat'] ?? '',
      'sellerPhoto': _publicUrl(
        storePhoto.isNotEmpty ? storePhoto : profilePhoto,
      ),
      'sellerLatitude': row['latitude_toko'] ?? sellerFallback?['latitude'],
      'sellerLongitude': row['longitude_toko'] ?? sellerFallback?['longitude'],
      'images': paths.map(_publicUrl).toList(),
      'imagePaths': paths,
      'views': row['jumlah_dilihat'] ?? 0,
      'status': productStatus == 'tersedia'
          ? 'Tersedia'
          : (productStatus == 'terjual' ? 'Terjual' : productStatus),
      'status_produk': productStatus,
      'createdAt': row['dibuat_pada'],
    };
  }

  /// Mengisi id_toko dari relasi pemilik produk jika view katalog tidak
  /// menyertakan id_toko. Relasi toko yang benar adalah toko.id_mahasiswa.
  Future<List<Map<String, dynamic>>> _attachMissingStoreIds(
    List<Map<String, dynamic>> products,
  ) async {
    final needsLookup = products.where((product) {
      final storeId = (product['id_toko'] ?? '').toString().trim();
      final ownerId = (product['id_mahasiswa'] ?? '').toString().trim();
      return storeId.isEmpty && ownerId.isNotEmpty;
    }).toList();
    if (needsLookup.isEmpty) return products;

    final ownerIds = needsLookup
        .map((product) => product['id_mahasiswa'].toString())
        .toSet()
        .toList();

    try {
      final rows = await _client
          .from('toko')
          .select('id_toko,id_mahasiswa')
          .inFilter('id_mahasiswa', ownerIds);
      final storeByOwner = <String, String>{};
      for (final row in List<Map<String, dynamic>>.from(rows)) {
        final ownerId = (row['id_mahasiswa'] ?? '').toString();
        final storeId = (row['id_toko'] ?? '').toString();
        if (ownerId.isNotEmpty && storeId.isNotEmpty) {
          storeByOwner[ownerId] = storeId;
        }
      }

      return products.map((product) {
        final existingId = (product['id_toko'] ?? '').toString().trim();
        if (existingId.isNotEmpty) return product;
        final ownerId = (product['id_mahasiswa'] ?? '').toString();
        final resolvedId = storeByOwner[ownerId];
        if (resolvedId == null) return product;
        return {...product, 'id_toko': resolvedId};
      }).toList();
    } catch (_) {
      // Jangan gagalkan pemuatan katalog jika kebijakan RLS tidak
      // mengizinkan lookup toko; UI tetap dapat menampilkan produk.
      return products;
    }
  }

  Future<List<Map<String, dynamic>>> loadCatalogProducts() async {
    final rows = await _client
        .from('view_katalog_produk')
        .select()
        .order('dibuat_pada', ascending: false);
    final products = List<Map<String, dynamic>>.from(rows);
    final ids = products.map((p) => p['id_produk'].toString()).toList();
    final grouped = _groupImages(await _loadImages(ids));
    final mapped = products
        .map(
          (p) => _mapProduct(p, grouped[p['id_produk'].toString()] ?? const []),
        )
        .toList();
    return _attachMissingStoreIds(mapped);
  }

  Future<List<Map<String, dynamic>>> loadMyProducts({
    Map<String, dynamic>? sellerFallback,
  }) async {
    final rows = await _client
        .from('produk')
        .select()
        .eq('id_mahasiswa', userId)
        .order('dibuat_pada', ascending: false);
    final products = List<Map<String, dynamic>>.from(rows);
    if (products.isEmpty) return [];
    final ids = products.map((p) => p['id_produk'].toString()).toList();
    final categoryIds = products
        .map((p) => p['id_kategori'].toString())
        .toSet()
        .toList();
    final categories = await _client
        .from('kategori')
        .select('id_kategori,nama_kategori')
        .inFilter('id_kategori', categoryIds);
    final categoryMap = {
      for (final c in List<Map<String, dynamic>>.from(categories))
        c['id_kategori'].toString(): c['nama_kategori'].toString(),
    };
    final grouped = _groupImages(await _loadImages(ids));
    return products.map((p) {
      final row = <String, dynamic>{
        ...p,
        'nama_kategori': categoryMap[p['id_kategori'].toString()] ?? 'Lainnya',
      };
      return _mapProduct(
        row,
        grouped[p['id_produk'].toString()] ?? const [],
        sellerFallback: sellerFallback,
      );
    }).toList();
  }

  /// Memuat satu produk berdasarkan ID dari katalog publik yang dapat diakses
  /// pengguna login, lalu mengubahnya ke bentuk Map yang dipakai UI MAVORA.
  Future<Map<String, dynamic>> loadProductById(String productId) async {
    final row = await _client
        .from('view_katalog_produk')
        .select()
        .eq('id_produk', productId)
        .maybeSingle();

    if (row == null) {
      throw const FormatException(
        'Produk tidak ditemukan atau sudah tidak tersedia di katalog.',
      );
    }

    final images = await _loadImages([productId]);
    final product = _mapProduct(Map<String, dynamic>.from(row), images);
    final resolved = await _attachMissingStoreIds([product]);
    return resolved.first;
  }

  Future<int> incrementProductView(String productId) async {
    final result = await _client.rpc(
      'increment_mavora_product_view',
      params: {'p_id_produk': productId},
    );
    return (result as num?)?.toInt() ?? 0;
  }

  Future<Set<String>> loadFavoriteIds() async {
    final rows = await _client
        .from('favorit')
        .select('id_produk')
        .eq('id_mahasiswa', userId);
    return List<Map<String, dynamic>>.from(
      rows,
    ).map((r) => r['id_produk'].toString()).toSet();
  }

  Future<void> setFavorite(String productId, bool favorite) async {
    if (favorite) {
      await _client.from('favorit').insert({
        'id_mahasiswa': userId,
        'id_produk': productId,
      });
    } else {
      await _client
          .from('favorit')
          .delete()
          .eq('id_mahasiswa', userId)
          .eq('id_produk', productId);
    }
  }

  Future<String> _uploadImage(File file, String folder) async {
    final bytes = await file.readAsBytes();
    if (bytes.length > 5 * 1024 * 1024) {
      throw const FormatException(
        'Ukuran foto melebihi batas 5 MB. Pilih foto yang lebih kecil.',
      );
    }
    final name =
        '${DateTime.now().microsecondsSinceEpoch}_${_filename(file.path)}';
    final path = '$userId/$folder/$name';
    await _client.storage
        .from(bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: _mimeType(file.path),
            upsert: false,
          ),
        );
    return path;
  }

  double _parsePrice(dynamic value) {
    final digits = value.toString().replaceAll(RegExp(r'[^0-9]'), '');
    final parsed = double.tryParse(digits);
    if (parsed == null || parsed < ProductPolicy.minimumPrice) {
      throw const FormatException('Harga minimal produk adalah Rp1.000.');
    }
    return parsed;
  }

  Future<Map<String, dynamic>> createProduct(
    Map<String, dynamic> form,
    List<File> images,
  ) async {
    if (images.isEmpty || images.length > 5) {
      throw const FormatException('Produk harus memiliki 1 sampai 5 foto.');
    }
    for (final field in [
      'name',
      'description',
      'category',
      'condition',
      'region',
    ]) {
      if ((form[field] ?? '').toString().trim().isEmpty) {
        throw FormatException('Field $field wajib diisi.');
      }
    }
    if (ProductPolicy.prohibitedTermIn(
          form['name'].toString(),
          form['description'].toString(),
        ) !=
        null) {
      throw const FormatException(
        'Produk mengandung kata atau barang yang dilarang.',
      );
    }
    final category = await _client
        .from('kategori')
        .select('id_kategori')
        .eq('nama_kategori', form['category'].toString())
        .single();
    final created = await _client
        .from('produk')
        .insert({
          'id_mahasiswa': userId,
          'id_kategori': category['id_kategori'],
          'nama_produk': form['name'].toString().trim(),
          'deskripsi': form['description'].toString().trim(),
          'harga': _parsePrice(form['price']),
          'kondisi': _conditionValue(form['condition'].toString()),
          'lokasi_cod': _regionValue(form['region'].toString()),
        })
        .select('id_produk')
        .single();

    final productId = created['id_produk'].toString();
    final uploaded = <String>[];
    try {
      for (var i = 0; i < images.length; i++) {
        uploaded.add(await _uploadImage(images[i], 'produk/$productId'));
      }
      await _client.from('gambar_produk').insert([
        for (var i = 0; i < uploaded.length; i++)
          {
            'id_produk': productId,
            'storage_path': uploaded[i],
            'urutan': i + 1,
          },
      ]);
    } catch (_) {
      if (uploaded.isNotEmpty) {
        try {
          await _client.storage.from(bucket).remove(uploaded);
        } catch (_) {}
      }
      // Produk baru belum memiliki percakapan; hapus barisnya agar tidak
      // tersisa produk tanpa foto. Status nonaktif sudah tidak valid di DB.
      try {
        await _client
            .from('produk')
            .delete()
            .eq('id_produk', productId)
            .eq('id_mahasiswa', userId);
      } catch (_) {}
      rethrow;
    }
    final account = await loadAccountBundle();
    return (await loadMyProducts(
      sellerFallback: account['sellerProfile'] as Map<String, dynamic>?,
    )).firstWhere((p) => p['id'] == productId);
  }

  Future<Map<String, dynamic>> updateProduct(
    Map<String, dynamic> product,
    List<String> selectedImages,
  ) async {
    final id = product['id'].toString();
    if (selectedImages.isEmpty || selectedImages.length > 5) {
      throw const FormatException('Produk harus memiliki 1 sampai 5 foto.');
    }
    for (final field in [
      'name',
      'description',
      'category',
      'condition',
      'region',
    ]) {
      if ((product[field] ?? '').toString().trim().isEmpty) {
        throw FormatException('Field $field wajib diisi.');
      }
    }
    if (ProductPolicy.prohibitedTermIn(
          product['name'].toString(),
          product['description'].toString(),
        ) !=
        null) {
      throw const FormatException(
        'Produk mengandung kata atau barang yang dilarang.',
      );
    }
    final category = await _client
        .from('kategori')
        .select('id_kategori')
        .eq('nama_kategori', product['category'].toString())
        .single();
    await _client
        .from('produk')
        .update({
          'id_kategori': category['id_kategori'],
          'nama_produk': product['name'].toString().trim(),
          'deskripsi': product['description'].toString().trim(),
          'harga': _parsePrice(product['price']),
          'kondisi': _conditionValue(product['condition'].toString()),
          'lokasi_cod': _regionValue(product['region'].toString()),
          'status_produk':
              product['status'] == 'Terjual' ||
                  product['status_produk'] == 'terjual'
              ? 'terjual'
              : 'tersedia',
          'diperbarui_pada': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id_produk', id);

    final retainedPaths = <String>[];
    final newFiles = <File>[];
    final oldPaths = List<String>.from(
      product['imagePaths'] as List? ?? const [],
    );
    final oldUrls = List<String>.from(product['images'] as List? ?? const []);
    for (final item in selectedImages) {
      final oldIndex = oldUrls.indexOf(item);
      if (oldIndex >= 0 && oldIndex < oldPaths.length) {
        retainedPaths.add(oldPaths[oldIndex]);
      } else if (!item.startsWith('http://') && !item.startsWith('https://')) {
        newFiles.add(File(item));
      }
    }
    final uploaded = <String>[];
    for (final file in newFiles) {
      final bytes = await file.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        throw const FormatException(
          'Ukuran foto melebihi batas 5 MB. Pilih foto yang lebih kecil.',
        );
      }
      final name =
          '${DateTime.now().microsecondsSinceEpoch}_${_filename(file.path)}';
      final path = '$userId/produk/$id/$name';
      await _client.storage
          .from(bucket)
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: _mimeType(file.path),
              upsert: false,
            ),
          );
      uploaded.add(path);
    }
    final finalPaths = [...retainedPaths, ...uploaded];
    try {
      await _client.from('gambar_produk').delete().eq('id_produk', id);
      await _client.from('gambar_produk').insert([
        for (var i = 0; i < finalPaths.length; i++)
          {'id_produk': id, 'storage_path': finalPaths[i], 'urutan': i + 1},
      ]);
    } catch (_) {
      // Pulihkan relasi foto lama jika penggantian metadata gagal.
      try {
        await _client.from('gambar_produk').delete().eq('id_produk', id);
        if (oldPaths.isNotEmpty) {
          await _client.from('gambar_produk').insert([
            for (var i = 0; i < oldPaths.length; i++)
              {'id_produk': id, 'storage_path': oldPaths[i], 'urutan': i + 1},
          ]);
        }
      } catch (_) {}
      if (uploaded.isNotEmpty) {
        try {
          await _client.storage.from(bucket).remove(uploaded);
        } catch (_) {}
      }
      rethrow;
    }
    final removed = oldPaths
        .where((path) => !retainedPaths.contains(path))
        .toList();
    if (removed.isNotEmpty) {
      try {
        await _client.storage.from(bucket).remove(removed);
      } catch (_) {}
    }
    final account = await loadAccountBundle();
    return (await loadMyProducts(
      sellerFallback: account['sellerProfile'] as Map<String, dynamic>?,
    )).firstWhere((p) => p['id'] == id);
  }

  Future<Map<String, dynamic>> saveShopProfile(
    Map<String, dynamic> form,
  ) async {
    final current = form['fotoTokoPath']?.toString() ?? '';
    String? photoPath = current.isEmpty ? null : current;
    final localPhoto = form['fotoToko']?.toString() ?? '';
    var newlyUploadedPhoto = '';
    if (localPhoto.isNotEmpty && !localPhoto.startsWith('http')) {
      newlyUploadedPhoto = await _uploadImage(File(localPhoto), 'toko');
      photoPath = newlyUploadedPhoto;
    }
    final accountProfile = await _client
        .from('profil_pengguna')
        .select('username')
        .eq('id_mahasiswa', userId)
        .single();
    final values = <String, dynamic>{
      'nama_toko': form['namaToko'].toString().trim(),
      'bio': (form['bio'] ?? '').toString().trim(),
      'nomor_whatsapp': form['whatsapp'].toString().replaceAll(
        RegExp(r'[^0-9]'),
        '',
      ),
      'alamat': form['alamat'].toString().trim(),
      'latitude': form['latitude'],
      'longitude': form['longitude'],
      'foto_toko_path': photoPath,
    };
    final existingShop = await _client
        .from('toko')
        .select('id_toko')
        .eq('id_mahasiswa', userId)
        .maybeSingle();
    late final Map<String, dynamic> row;
    try {
      row = existingShop == null
          ? await _client
                .from('toko')
                .insert({'id_mahasiswa': userId, ...values})
                .select()
                .single()
          : await _client
                .from('toko')
                .update({
                  ...values,
                  'diperbarui_pada': DateTime.now().toUtc().toIso8601String(),
                })
                .eq('id_mahasiswa', userId)
                .select()
                .single();
    } catch (_) {
      if (newlyUploadedPhoto.isNotEmpty) {
        try {
          await _client.storage.from(bucket).remove([newlyUploadedPhoto]);
        } catch (_) {}
      }
      rethrow;
    }
    if (current.isNotEmpty && current != row['foto_toko_path']?.toString()) {
      try {
        await _client.storage.from(bucket).remove([current]);
      } catch (_) {}
    }
    return {
      'idToko': row['id_toko'],
      'namaToko': row['nama_toko'],
      'bio': row['bio'] ?? '',
      'whatsapp': row['nomor_whatsapp'],
      'alamat': row['alamat'],
      'fotoToko': _publicUrl(row['foto_toko_path']?.toString()),
      'fotoTokoPath': row['foto_toko_path'] ?? '',
      'latitude': row['latitude'],
      'longitude': row['longitude'],
      'username': form['username'] ?? accountProfile['username'] ?? '',
    };
  }

  Future<Map<String, dynamic>> savePersonalProfile(
    Map<String, dynamic> form,
  ) async {
    final photoLocal = form['fotoPath']?.toString() ?? '';
    String? photoPath = form['fotoProfilPath']?.toString();
    if (photoPath != null && photoPath.isEmpty) photoPath = null;
    if (photoLocal.isNotEmpty && !photoLocal.startsWith('http')) {
      photoPath = await _uploadImage(File(photoLocal), 'profil');
    }
    final name = form['nama'].toString().trim();
    final whatsapp =
        form['whatsapp']?.toString().replaceAll(RegExp(r'[^0-9]'), '') ?? '';
    try {
      await _client
          .from('mahasiswa')
          .update({
            'nama': name,
            'nomor_whatsapp': whatsapp.isEmpty ? null : whatsapp,
            'diperbarui_pada': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', userId);
      await _client
          .from('profil_pengguna')
          .update({
            'username': form['username'].toString().trim(),
            'nama_tampilan': name,
            'bio': (form['bio'] ?? '').toString().trim(),
            'foto_profil_path': photoPath,
            'diperbarui_pada': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id_mahasiswa', userId);
    } catch (_) {
      final newPhoto = photoPath ?? '';
      final oldPhoto = form['fotoProfilPath']?.toString() ?? '';
      if (newPhoto.isNotEmpty && newPhoto != oldPhoto) {
        try {
          await _client.storage.from(bucket).remove([newPhoto]);
        } catch (_) {}
      }
      rethrow;
    }
    final oldPhoto = form['fotoProfilPath']?.toString() ?? '';
    if (oldPhoto.isNotEmpty && oldPhoto != photoPath) {
      try {
        await _client.storage.from(bucket).remove([oldPhoto]);
      } catch (_) {}
    }
    return {
      ...form,
      'fotoProfilPath': photoPath ?? '',
      'fotoProfil': _publicUrl(photoPath),
    };
  }

  Future<List<Map<String, dynamic>>> loadNotifications() async {
    final rows = await _client
        .from('notifikasi')
        .select()
        .eq('id_mahasiswa', userId)
        .order('dibuat_pada', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Stream<List<Map<String, dynamic>>> streamNotifications() {
    return _client
        .from('notifikasi')
        .stream(primaryKey: ['id_notifikasi'])
        .eq('id_mahasiswa', userId)
        .order('dibuat_pada', ascending: false);
  }

  Future<void> markNotificationRead(String id) async {
    await _client
        .from('notifikasi')
        .update({'dibaca_pada': DateTime.now().toUtc().toIso8601String()})
        .eq('id_notifikasi', id)
        .eq('id_mahasiswa', userId);
  }

  Future<Map<String, dynamic>> openOrCreateConversation(
    Map<String, dynamic> product,
  ) async {
    final productId = product['id'].toString();
    final sellerId = product['id_mahasiswa'].toString();
    if (sellerId == userId) {
      throw const FormatException(
        'Kamu tidak dapat mengirim pesan kepada diri sendiri.',
      );
    }
    final existing = await _client
        .from('percakapan')
        .select()
        .eq('id_produk', productId)
        .eq('id_pembeli', userId)
        .eq('id_penjual', sellerId)
        .maybeSingle();
    final row =
        existing ??
        await _client
            .from('percakapan')
            .insert({
              'id_produk': productId,
              'id_pembeli': userId,
              'id_penjual': sellerId,
            })
            .select()
            .single();
    return {
      'id': row['id_percakapan'].toString(),
      'id_percakapan': row['id_percakapan'].toString(),
      'id_produk': productId,
      'sellerId': sellerId,
      'buyerId': userId,
      'name': product['seller'] ?? 'Penjual MAVORA',
      'product': product['name'] ?? 'Produk',
      'productImage': (product['images'] as List? ?? const []).isNotEmpty
          ? product['images'][0].toString()
          : '',
      'productPrice': product['price'] ?? '',
      'productRegion': product['region'] ?? '',
      'productCondition': product['condition'] ?? '',
      'sellerPhoto': product['sellerPhoto'] ?? '',
      'message': row['pesan_terakhir'] ?? 'Mulai percakapan',
      'time': row['pesan_terakhir_pada'] ?? 'Baru',
      'unread': false,
    };
  }

  /// Stream perubahan daftar percakapan milik pengguna yang sedang login.
  /// Kebijakan RLS pada tabel percakapan membatasi baris ke peserta terkait.
  /// Pemanggil menggunakan perubahan ini sebagai pemicu untuk memuat ulang
  /// ringkasan percakapan beserta profil peserta dan informasi produknya.
  Stream<List<Map<String, dynamic>>> streamConversationChanges() {
    return _client
        .from('percakapan')
        .stream(primaryKey: ['id_percakapan'])
        .order('diperbarui_pada', ascending: false);
  }

  Future<List<Map<String, dynamic>>> loadConversations() async {
    // Menandai tahap query agar sumber error UUID dapat diketahui dengan tepat.
    Future<T> runChatStage<T>(String stage, Future<T> Function() action) async {
      try {
        return await action();
      } catch (error) {
        throw Exception('Chat [$stage]: $error');
      }
    }

    bool isValidUuid(dynamic value) {
      if (value == null) return false;
      final id = value.toString().trim();
      return RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-[89aAbB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
      ).hasMatch(id);
    }

    final currentId = userId;
    if (!isValidUuid(currentId)) {
      throw const FormatException('ID akun tidak valid. Silakan login ulang.');
    }

    final rawRows = await runChatStage(
      'ambil daftar percakapan',
      () => _client
          .from('percakapan')
          .select()
          .or('id_pembeli.eq.$currentId,id_penjual.eq.$currentId')
          .order('diperbarui_pada', ascending: false),
    );

    final conversations = List<Map<String, dynamic>>.from(rawRows)
        .where(
          (row) =>
              isValidUuid(row['id_percakapan']) &&
              isValidUuid(row['id_pembeli']) &&
              isValidUuid(row['id_penjual']),
        )
        .toList();
    if (conversations.isEmpty) return [];

    // Produk yang sudah dihapus memang memiliki id_produk NULL. Jangan pernah
    // mengirim nilai NULL atau teks "null" ke filter UUID.
    final productIds = conversations
        .map((row) => row['id_produk'])
        .where(isValidUuid)
        .map((id) => id.toString())
        .toSet()
        .toList();

    final products = productIds.isEmpty
        ? <Map<String, dynamic>>[]
        : List<Map<String, dynamic>>.from(
            await runChatStage(
              'ambil detail produk',
              () => _client
                  .from('view_katalog_produk')
                  .select()
                  .inFilter('id_produk', productIds),
            ),
          );
    final productMap = {
      for (final product in products)
        if (isValidUuid(product['id_produk']))
          product['id_produk'].toString(): product,
    };

    final conversationIds = conversations
        .map((row) => row['id_percakapan'].toString())
        .toList();
    final participantIds = conversations
        .map(
          (row) => row['id_pembeli'].toString() == currentId
              ? row['id_penjual']
              : row['id_pembeli'],
        )
        .where(isValidUuid)
        .map((id) => id.toString())
        .toSet()
        .toList();

    final unreadRaw = await runChatStage(
      'ambil jumlah pesan belum dibaca',
      () => _client
          .from('pesan')
          .select('id_percakapan,id_pengirim,dibaca_pada')
          .inFilter('id_percakapan', conversationIds)
          .neq('id_pengirim', currentId)
          .isFilter('dibaca_pada', null)
          .isFilter('dihapus_pada', null),
    );
    final unreadRows = List<Map<String, dynamic>>.from(unreadRaw);
    final unreadCounts = <String, int>{};
    for (final message in unreadRows) {
      final conversationId = message['id_percakapan'];
      if (!isValidUuid(conversationId)) continue;
      final key = conversationId.toString();
      unreadCounts[key] = (unreadCounts[key] ?? 0) + 1;
    }

    final participantRaw = participantIds.isEmpty
        ? <Map<String, dynamic>>[]
        : await runChatStage(
            'ambil profil lawan bicara',
            () => _client
                .from('view_profil_penjual')
                .select()
                .inFilter('id_mahasiswa', participantIds),
          );
    final participantRows = List<Map<String, dynamic>>.from(participantRaw);
    final participantMap = {
      for (final participant in participantRows)
        if (isValidUuid(participant['id_mahasiswa']))
          participant['id_mahasiswa'].toString(): participant,
    };

    return conversations.map((row) {
      final conversationId = row['id_percakapan'].toString();
      final productId = row['id_produk'];
      final product = isValidUuid(productId)
          ? productMap[productId.toString()] ?? <String, dynamic>{}
          : <String, dynamic>{};
      final isBuyer = row['id_pembeli'].toString() == currentId;
      final otherId = (isBuyer ? row['id_penjual'] : row['id_pembeli'])
          .toString();
      final other = participantMap[otherId] ?? <String, dynamic>{};
      final unreadCount = unreadCounts[conversationId] ?? 0;
      final productDeleted = productId == null;

      return {
        'id': conversationId,
        'id_percakapan': conversationId,
        'id_produk': isValidUuid(productId) ? productId.toString() : '',
        'sellerId': row['id_penjual'].toString(),
        'buyerId': row['id_pembeli'].toString(),
        'name': isBuyer
            ? (product['nama_toko'] ??
                  product['nama_penjual'] ??
                  other['nama_toko'] ??
                  other['nama_tampilan'] ??
                  'Penjual')
            : (other['nama_tampilan'] ?? other['username'] ?? 'Pembeli'),
        'product':
            product['nama_produk'] ??
            row['nama_produk_snapshot'] ??
            (productDeleted ? 'Produk telah dihapus' : 'Produk tidak tersedia'),
        'productPrice':
            product['harga']?.toString() ??
            row['harga_produk_snapshot']?.toString() ??
            '',
        'sellerPhoto': isBuyer
            ? _publicUrl(
                product['foto_toko_path']?.toString() ??
                    product['foto_profil_path']?.toString() ??
                    other['foto_toko_path']?.toString(),
              )
            : _publicUrl(other['foto_profil_path']?.toString()),
        'productImage': _publicUrl(
          product['foto_utama']?.toString() ??
              row['foto_produk_snapshot_path']?.toString(),
        ),
        'message': row['pesan_terakhir'] ?? 'Mulai percakapan',
        'time': row['pesan_terakhir_pada'] ?? '',
        'unread': unreadCount > 0,
        'unreadCount': unreadCount,
      };
    }).toList();
  }

  Stream<List<Map<String, dynamic>>> streamMessages(String conversationId) {
    return _client
        .from('pesan')
        .stream(primaryKey: ['id_pesan'])
        .eq('id_percakapan', conversationId)
        .order('dibuat_pada');
  }

  Future<void> sendMessage(String conversationId, String message) async {
    final text = message.trim();
    if (text.isEmpty) return;

    // Trigger AFTER INSERT di database memperbarui ringkasan percakapan
    // dan membuat notifikasi. Client tidak memiliki izin UPDATE percakapan.
    await _client.from('pesan').insert({
      'id_percakapan': conversationId,
      'id_pengirim': userId,
      'isi_pesan': text,
    });
  }

  /// Menghapus pesan secara lunak. Database membatasi operasi ini kepada
  /// pengirim pesan dan mengganti isi pesan dengan penanda penghapusan.
  Future<void> deleteMessage(String messageId) async {
    final rows = await _client
        .from('pesan')
        .update({'dihapus_pada': DateTime.now().toUtc().toIso8601String()})
        .eq('id_pesan', messageId)
        .eq('id_pengirim', userId)
        .isFilter('dihapus_pada', null)
        .select('id_pesan');

    if (rows.isEmpty) {
      throw Exception(
        'Pesan tidak ditemukan, bukan milik Anda, atau sudah dihapus.',
      );
    }
  }

  Future<void> markConversationRead(String conversationId) async {
    final readAt = DateTime.now().toUtc().toIso8601String();

    // Peserta hanya diberi izin UPDATE kolom dibaca_pada pada tabel pesan.
    // Pesan yang sudah dihapus tidak perlu ditandai dibaca kembali.
    await _client
        .from('pesan')
        .update({'dibaca_pada': readAt})
        .eq('id_percakapan', conversationId)
        .neq('id_pengirim', userId)
        .isFilter('dibaca_pada', null)
        .isFilter('dihapus_pada', null);
  }

  Future<void> deleteProduct(String productId) async {
    // Periksa kepemilikan terlebih dahulu sebelum mengubah berkas Storage.
    final ownedProduct = await _client
        .from('produk')
        .select('id_produk')
        .eq('id_produk', productId)
        .eq('id_mahasiswa', userId)
        .maybeSingle();

    if (ownedProduct == null) {
      throw Exception('Produk tidak ditemukan atau bukan milik akun ini.');
    }

    // Ambil foto menurut urutan. Trigger snapshot memakai foto dengan urutan 1.
    final imageRows = await _client
        .from('gambar_produk')
        .select('storage_path,urutan')
        .eq('id_produk', productId)
        .order('urutan');

    final imagePaths = imageRows
        .map((row) => row['storage_path'] as String?)
        .whereType<String>()
        .where((path) => path.isNotEmpty)
        .toList();

    // Pemilik adalah peserta percakapan sehingga RLS mengizinkan pembacaan ini.
    final conversationRows = await _client
        .from('percakapan')
        .select('id_percakapan')
        .eq('id_produk', productId)
        .limit(1);

    final hasConversation = conversationRows.isNotEmpty;
    final primaryImagePath = imagePaths.isEmpty ? null : imagePaths.first;

    // Jika ada percakapan, simpan objek foto utama untuk snapshot. Database
    // hanya menyimpan storage_path, bukan salinan fisik foto.
    final pathsToRemove = imagePaths
        .where((path) => !hasConversation || path != primaryImagePath)
        .toList();

    // Hapus objek saat baris produk masih ada. RLS Storage mengharuskan
    // pemilik masih memiliki baris produk untuk menghapus path produk.
    if (pathsToRemove.isNotEmpty) {
      await _client.storage.from(bucket).remove(pathsToRemove);
    }

    // Trigger BEFORE DELETE menyimpan snapshot produk; FK mengatur id_produk
    // menjadi NULL tanpa menghapus isi percakapan.
    final deletedRows = await _client
        .from('produk')
        .delete()
        .eq('id_produk', productId)
        .eq('id_mahasiswa', userId)
        .select('id_produk');

    if (deletedRows.isEmpty) {
      throw Exception('Produk tidak ditemukan atau bukan milik akun ini.');
    }
  }
}
