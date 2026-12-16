import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:app_links/app_links.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';

import 'jual_produk_screen.dart';
import 'profil_toko_screen.dart';
import 'chat_screen.dart';
import 'profil_saya_screen.dart';
import 'services/mavora_data_service.dart';
import 'core/mavora_image.dart';
import 'core/product_policy.dart';

const Color homeBlue = Color(0xFF0875E8);
const Color homeLightBlue = Color(0xFFDCEEFF);
const Color homeBackground = Color(0xFFF7FAFE);

class HomeScreen extends StatefulWidget {
  final VoidCallback? onLogout;

  const HomeScreen({super.key, this.onLogout});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final MavoraDataService dataService = MavoraDataService();
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _productLinkSubscription;
  Completer<void>? _remoteLoadCompleter;
  StreamSubscription<List<Map<String, dynamic>>>?
  _badgeConversationSubscription;
  StreamSubscription<List<Map<String, dynamic>>>?
  _badgeNotificationSubscription;
  int unreadChatCount = 0;
  int unreadNotificationCount = 0;

  void _listenUnreadBadges() {
    _refreshUnreadChatCount();
    _refreshUnreadNotificationCount();
    _badgeConversationSubscription = dataService
        .streamConversationChanges()
        .listen(
          (_) => _refreshUnreadChatCount(),
          onError: (Object error) {
            debugPrint('MAVORA unread chat badge stream error: $error');
          },
        );

    _badgeNotificationSubscription = dataService.streamNotifications().listen(
      (rows) {
        if (!mounted) return;
        final count = rows.where((row) => row['dibaca_pada'] == null).length;
        if (count != unreadNotificationCount) {
          setState(() => unreadNotificationCount = count);
        }
      },
      onError: (Object error) {
        debugPrint('MAVORA notification badge stream error: $error');
      },
    );
  }

  Future<void> _refreshUnreadChatCount() async {
    try {
      final conversations = await dataService.loadConversations();
      // Badge menghitung jumlah percakapan/orang yang punya pesan belum
      // dibaca, bukan jumlah seluruh pesan di dalam satu percakapan.
      final count = conversations
          .where((chat) => ((chat['unreadCount'] as num?)?.toInt() ?? 0) > 0)
          .length;
      if (!mounted || count == unreadChatCount) return;
      setState(() => unreadChatCount = count);
    } catch (error) {
      debugPrint('MAVORA unread chat badge refresh failed: $error');
    }
  }

  Future<void> _refreshUnreadNotificationCount() async {
    try {
      final rows = await dataService.loadNotifications();
      final count = rows.where((row) => row['dibaca_pada'] == null).length;
      if (!mounted || count == unreadNotificationCount) return;
      setState(() => unreadNotificationCount = count);
    } catch (error) {
      debugPrint('MAVORA unread notification badge refresh failed: $error');
    }
  }

  Widget _notificationBadgeIcon(IconData icon) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon, color: homeBlue, size: 27),
        if (unreadNotificationCount > 0)
          Positioned(
            right: -7,
            top: -7,
            child: _unreadBadge(unreadNotificationCount),
          ),
      ],
    );
  }

  Widget _unreadBadge(int count) {
    return Container(
      constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: Colors.redAccent,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 1.2),
      ),
      alignment: Alignment.center,
      child: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _chatNavigationIcon() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Icon(Icons.chat_bubble_outline),
        if (unreadChatCount > 0)
          Positioned(right: -9, top: -7, child: _unreadBadge(unreadChatCount)),
      ],
    );
  }

  String? _lastOpenedSharedProductId;
  bool loadingRemoteData = true;
  bool _remoteLoadInProgress = false;
  Map<String, dynamic> profileData = {};
  List<Map<String, dynamic>> storeDirectory = [];
  final TextEditingController storeSearchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadRemoteData();
    _listenUnreadBadges();
    _initProductDeepLinks();
  }

  Future<void> _initProductDeepLinks() async {
    // Dengarkan link saat aplikasi sudah berjalan.
    _productLinkSubscription = _appLinks.uriLinkStream.listen(
      _handleProductDeepLink,
      onError: (Object error) {
        debugPrint('MAVORA product link stream error: $error');
      },
    );

    // Ambil link yang membuka aplikasi dari kondisi tertutup.
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        await _handleProductDeepLink(initialUri);
      }
    } catch (error) {
      debugPrint('MAVORA initial product link error: $error');
    }
  }

  Future<void> _handleProductDeepLink(Uri uri) async {
    if (uri.scheme != 'mavora' || uri.host != 'produk') return;

    final productId = uri.pathSegments.isNotEmpty
        ? uri.pathSegments.first.trim()
        : (uri.queryParameters['id'] ?? '').trim();
    if (productId.isEmpty || productId == _lastOpenedSharedProductId) return;

    // Pastikan katalog selesai dimuat sebelum mencari produk.
    await _loadRemoteData();
    if (!mounted) return;

    Map<String, dynamic>? sharedProduct;
    for (final product in [...products, ...myProducts]) {
      if (product['id']?.toString() == productId) {
        sharedProduct = product;
        break;
      }
    }

    if (sharedProduct == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produk tidak ditemukan atau sudah tidak tersedia.'),
        ),
      );
      return;
    }

    _lastOpenedSharedProductId = productId;
    if (selectedIndex != 0) {
      setState(() => selectedIndex = 0);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) bukaDetailProduk(sharedProduct!);
    });
  }

  Future<void> _loadRemoteData() async {
    if (_remoteLoadInProgress) {
      await _remoteLoadCompleter?.future;
      return;
    }
    _remoteLoadInProgress = true;
    final loadCompleter = Completer<void>();
    _remoteLoadCompleter = loadCompleter;
    if (mounted && !loadingRemoteData) {
      setState(() => loadingRemoteData = true);
    }
    try {
      final bundle = await dataService.loadAccountBundle();
      final remoteCategories = await dataService.loadCategories();
      final catalog = await dataService.loadCatalogProducts();
      final own = await dataService.loadMyProducts(
        sellerFallback: bundle['sellerProfile'] as Map<String, dynamic>?,
      );
      final favorites = await dataService.loadFavoriteIds();
      // Kegagalan direktori toko tidak boleh menggagalkan katalog produk Home.
      var stores = storeDirectory;
      try {
        stores = await dataService.loadStoreDirectory();
      } catch (storeError) {
        debugPrint('MAVORA store directory load failed: $storeError');
      }
      for (final product in [...catalog, ...own]) {
        product['icon'] =
            categoryIcons[product['category']] ?? Icons.shopping_bag;
        product['color'] = homeLightBlue;
      }
      if (!mounted) return;
      setState(() {
        products
          ..clear()
          ..addAll(catalog);
        myProducts
          ..clear()
          ..addAll(own);
        if (remoteCategories.isNotEmpty) {
          categories = remoteCategories
              .map((row) => row['nama_kategori'].toString())
              .toList();
        }
        favoriteProducts
          ..clear()
          ..addAll(favorites);
        storeDirectory = stores;
        sellerProfile = bundle['sellerProfile'] as Map<String, dynamic>?;
        profileComplete = sellerProfile != null;
        profileData = Map<String, dynamic>.from(bundle['profileData'] as Map);
        loadingRemoteData = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => loadingRemoteData = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat data Mavora: $error')),
      );
    } finally {
      _remoteLoadInProgress = false;
      if (!loadCompleter.isCompleted) loadCompleter.complete();
      if (identical(_remoteLoadCompleter, loadCompleter)) {
        _remoteLoadCompleter = null;
      }
    }
  }

  int selectedIndex = 0;
  String selectedCategory = 'Semua';
  bool profileComplete = false;
  Map<String, dynamic>? sellerProfile;
  final List<Map<String, dynamic>> myProducts = [];

  void tambahProduk(Map<String, dynamic> product) {
    setState(() {
      myProducts.insert(0, product);
      selectedIndex = 4;
    });
  }

  final TextEditingController searchController = TextEditingController();

  final Set<String> favoriteProducts = {};
  String? selectedMoreCategory;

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

  final Map<String, IconData> categoryIcons = {
    'Elektronik': Icons.devices,
    'Fashion': Icons.checkroom,
    'Kecantikan': Icons.face_retouching_natural,
    'Kesehatan': Icons.health_and_safety,
    'Makanan & Minuman': Icons.restaurant,
    'Buku & Alat Tulis': Icons.menu_book,
    'Perlengkapan Kuliah': Icons.school,
    'Sewa Rumah & Kost': Icons.house,
    'Hobi & Koleksi': Icons.interests,
    'Olahraga': Icons.sports_soccer,
    'Otomotif': Icons.directions_car,
    'Jasa': Icons.handshake_outlined,
    'Lainnya': Icons.more_horiz,
  };

  final List<Map<String, dynamic>> products = [];

  @override
  void dispose() {
    unawaited(_productLinkSubscription?.cancel());
    unawaited(_badgeConversationSubscription?.cancel());
    unawaited(_badgeNotificationSubscription?.cancel());
    searchController.dispose();
    storeSearchController.dispose();
    super.dispose();
  }

  Future<void> toggleFavorite(Map<String, dynamic> product) async {
    final id = product['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final wasFavorite = favoriteProducts.contains(id);
    setState(() {
      if (wasFavorite) {
        favoriteProducts.remove(id);
      } else {
        favoriteProducts.add(id);
      }
    });
    try {
      await dataService.setFavorite(id, !wasFavorite);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        if (wasFavorite) {
          favoriteProducts.add(id);
        } else {
          favoriteProducts.remove(id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Favorit gagal diperbarui: $error')),
      );
    }
  }

  bool isFavorite(Map<String, dynamic> product) {
    return favoriteProducts.contains(product['id']?.toString() ?? '');
  }

  Future<void> bukaHalamanJual() async {
    if (!profileComplete) {
      final result = await Navigator.push<Map<String, dynamic>>(
        context,
        MaterialPageRoute(
          builder: (_) => ProfilTokoScreen(initialData: sellerProfile),
        ),
      );

      if (result == null || !mounted) return;

      try {
        final saved = await dataService.saveShopProfile(result);
        if (!mounted) return;
        setState(() {
          sellerProfile = saved;
          profileComplete = true;
          selectedIndex = 2;
        });
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan profil toko: $error')),
        );
      }

      return;
    }

    setState(() {
      selectedIndex = 2;
    });
  }

  List<Map<String, dynamic>> get filteredProducts {
    return products.where((product) {
      final matchesCategory =
          selectedCategory == 'Semua' ||
          product['category'] == selectedCategory;

      final matchesSearch = product['name'].toString().toLowerCase().contains(
        searchController.text.toLowerCase(),
      );

      return matchesCategory && matchesSearch;
    }).toList();
  }

  void bukaSemuaKategori() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 25),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Semua Kategori',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Pilih kategori sesuai kebutuhanmu.',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 18),
                Flexible(
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 9,
                      runSpacing: 11,
                      children: [
                        ...categories
                            .where((category) => category != 'Lainnya')
                            .map((category) {
                              return ActionChip(
                                avatar: Icon(
                                  categoryIcons[category] ?? Icons.category,
                                  color: homeBlue,
                                  size: 19,
                                ),
                                label: Text(category),
                                onPressed: () {
                                  setState(() {
                                    selectedCategory = category;
                                    selectedMoreCategory = category;
                                  });
                                  Navigator.pop(sheetContext);
                                },
                              );
                            }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void bukaKategori(String category) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BrowseProductsPage(
          products: products,
          categories: categories,
          categoryIcons: categoryIcons,
          initialCategory: category,
          favoriteProducts: favoriteProducts,
          onToggleFavorite: toggleFavorite,
          onOpenProduct: bukaDetailProduk,
        ),
      ),
    );
  }

  void bukaPencarian() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchProductsPage(
          products: products,
          categories: categories,
          categoryIcons: categoryIcons,
          favoriteProducts: favoriteProducts,
          onToggleFavorite: toggleFavorite,
          onOpenProduct: bukaDetailProduk,
          onSelectCategory: bukaKategori,
        ),
      ),
    );
  }

  Future<void> bukaNotifikasi() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MavoraNotificationsPage()),
    );
    if (!mounted) return;
    await _refreshUnreadNotificationCount();
  }

  void bukaDetailProduk(Map<String, dynamic> product) async {
    try {
      if (product['id_mahasiswa']?.toString() != dataService.currentUserId &&
          product['status_produk'] == 'tersedia') {
        product['views'] = await dataService.incrementProductView(
          product['id'].toString(),
        );
      }
    } catch (error) {
      debugPrint('MAVORA product view count update failed: $error');
    }
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductDetailPage(
          product: product,
          isFavorite: isFavorite(product),
          onToggleFavorite: () => toggleFavorite(product),
          sellerProducts: products
              .where(
                (p) =>
                    p['id_mahasiswa']?.toString() ==
                    product['id_mahasiswa']?.toString(),
              )
              .toList(),
          onOpenSellerProduct: bukaDetailProduk,
          onOpenSellerStore: () {
            final storeId = (product['id_toko'] ?? '').toString();
            if (storeId.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Profil toko penjual belum tersedia.'),
                ),
              );
              return;
            }
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PublicStoreProfilePage(
                  storeId: storeId,
                  onOpenProduct: bukaDetailProduk,
                ),
              ),
            );
          },
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  // Halaman khusus untuk produk yang dimiliki pengguna sendiri
  void bukaDetailProdukSaya(Map<String, dynamic> product) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SellerProductDetailPage(
          product: product,
          onEdit: () async {
            final updated = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (_) => EditSellerProductPage(
                  product: product,
                  onSave: dataService.updateProduct,
                  onDelete: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Hapus produk?'),
                        content: const Text(
                          'Produk akan dihapus permanen. Foto produk juga akan dihapus dari penyimpanan.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.pop(dialogContext, false),
                            child: const Text('Batal'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(dialogContext, true),
                            child: const Text(
                              'Hapus',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    );
                    if (confirm != true || !mounted) return;
                    try {
                      await dataService.deleteProduct(product['id'].toString());
                      if (!mounted) return;
                      setState(() {
                        myProducts.removeWhere(
                          (item) =>
                              item['id'].toString() == product['id'].toString(),
                        );
                        products.removeWhere(
                          (item) =>
                              item['id'].toString() == product['id'].toString(),
                        );
                      });
                      Navigator.pop(context); // tutup Edit Produk
                      Navigator.pop(context); // tutup Detail Produk
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Produk berhasil dihapus.'),
                        ),
                      );
                    } catch (error) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Gagal menghapus produk: $error'),
                          ),
                        );
                      }
                    }
                  },
                ),
              ),
            );
            if (updated == true && mounted) setState(() {});
          },
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      buildHome(),
      buildStorePage(),
      JualProdukScreen(
        onProductPosted: (product, images) async {
          final saved = await dataService.createProduct(product, images);
          final profil = sellerProfile ?? {};
          final produkDenganPenjual = <String, dynamic>{
            ...saved,
            'seller':
                profil['namaToko'] ?? saved['seller'] ?? 'Mahasiswa UMRAH',
            'sellerUsername': profil['username'] ?? '',
            'sellerBio': profil['bio'] ?? '',
            'sellerWhatsapp': profil['whatsapp'] ?? '',
            'sellerAddress': profil['alamat'] ?? '',
            'sellerPhoto': profil['fotoToko'] ?? '',
            'sellerLatitude': profil['latitude'],
            'sellerLongitude': profil['longitude'],
            'icon': categoryIcons[saved['category']] ?? Icons.shopping_bag,
            'color': homeLightBlue,
          };
          if (mounted) tambahProduk(produkDenganPenjual);
          return saved;
        },
      ),
      const ChatScreen(),
      ProfilSayaScreen(
        products: myProducts,
        favoriteProducts: products.where(isFavorite).toList(),
        onOpenFavorite: bukaDetailProduk,
        sellerProfile: sellerProfile,
        profileData: profileData,
        onOpenProduct: bukaDetailProdukSaya,
        onLogout: widget.onLogout,
        onProfileChanged: (profile) async {
          if (profile.containsKey('namaToko') ||
              profile['sudahPunyaToko'] == true) {
            final saved = await dataService.saveShopProfile(profile);
            if (!mounted) return saved;
            setState(() {
              profileComplete = true;
              sellerProfile = {...?sellerProfile, ...saved};
            });
            return saved;
          }
          final saved = await dataService.savePersonalProfile(profile);
          if (!mounted) return saved;
          setState(() => profileData = {...profileData, ...saved});
          return saved;
        },
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: IndexedStack(index: selectedIndex, children: pages),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        onTap: (index) {
          if (index == 2) {
            bukaHalamanJual();
          } else {
            setState(() {
              selectedIndex = index;
            });
            if (index == 0 || index == 1) {
              _loadRemoteData();
            }
            if (index == 3) {
              _refreshUnreadChatCount();
            }
          }
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: homeBlue,
        unselectedItemColor: Colors.grey,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.storefront_outlined),
            activeIcon: Icon(Icons.storefront),
            label: 'Toko',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline),
            label: 'Jual',
          ),
          BottomNavigationBarItem(
            icon: _chatNavigationIcon(),
            activeIcon: _chatNavigationIcon(),
            label: 'Chat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget buildHome() {
    final nearbyProducts = filteredProducts
        .where((product) => product['status'] == 'Tersedia')
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 25),
      children: [
        // HEADER MAVORA
        Row(
          children: [
            Image.asset(
              'assets/images/mavoralogo.jpeg',
              width: 52,
              height: 52,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) {
                return const Icon(
                  Icons.shopping_bag,
                  color: homeBlue,
                  size: 45,
                );
              },
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MAVORA',
                    style: TextStyle(
                      color: homeBlue,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Marketplace Mahasiswa UMRAH',
                    style: TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Notifikasi',
              onPressed: bukaNotifikasi,
              icon: _notificationBadgeIcon(Icons.notifications_none),
            ),
          ],
        ),

        const SizedBox(height: 30),

        Text(
          'Halo, ${(profileData['nama'] ?? 'Mahasiswa').toString()}! 👋',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          'Temukan kebutuhanmu di satu kampus.',
          style: TextStyle(color: Colors.grey, fontSize: 14),
        ),
        if (loadingRemoteData) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(minHeight: 2),
        ],

        const SizedBox(height: 23),

        // Halaman pencarian spesifik
        InkWell(
          borderRadius: BorderRadius.circular(17),
          onTap: bukaPencarian,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
            decoration: BoxDecoration(
              color: homeLightBlue.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Row(
              children: [
                Icon(Icons.search, color: homeBlue),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Cari barang yang kamu butuhkan...',
                    style: TextStyle(color: Colors.black54, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 28),

        // Judul Kategori
        Row(
          children: [
            const Icon(Icons.category, color: homeBlue, size: 29),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kategori',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Temukan barang sesuai kebutuhanmu',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 17),

        // Kategori
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 8,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 9,
            mainAxisSpacing: 13,
            childAspectRatio: 0.85,
          ),
          itemBuilder: (context, index) {
            final selectedHomeCategory = selectedMoreCategory ?? 'Elektronik';
            final remainingHomeCategories = categories
                .where((item) => item != 'Lainnya')
                .where((item) => item != selectedHomeCategory)
                .toList();
            final isMore = index == 7;
            final category = isMore
                ? 'Lainnya'
                : index == 0
                ? selectedHomeCategory
                : remainingHomeCategories[index - 1];

            final selected = selectedCategory == category && !isMore;

            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                if (isMore) {
                  bukaSemuaKategori();
                } else {
                  bukaKategori(category);
                }
              },
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: selected
                            ? homeBlue
                            : homeLightBlue.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(
                        isMore
                            ? Icons.more_horiz
                            : categoryIcons[category] ?? Icons.category,
                        color: selected ? Colors.white : homeBlue,
                        size: 30,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    category,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      color: selected ? homeBlue : Colors.black87,
                      fontWeight: selected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            );
          },
        ),

        const SizedBox(height: 28),

        // Produk terdekat
        sectionTitle(
          Icons.my_location,
          'Produk Tersedia',
          'Temukan produk terbaru dari mahasiswa UMRAH',
        ),

        const SizedBox(height: 14),

        if (nearbyProducts.isEmpty)
          emptyMessage('Belum ada produk tersedia.')
        else
          SizedBox(
            height: 235,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: nearbyProducts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                return productCard(nearbyProducts[index], width: 165);
              },
            ),
          ),

        const SizedBox(height: 28),

        const SizedBox(height: 30),

        // Tentang Mavora
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0875E8), Color(0xFF075BB5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: homeBlue.withValues(alpha: 0.18),
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            children: [
              Image.asset(
                'assets/images/mavoralogo.jpeg',
                width: 55,
                height: 55,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) {
                  return const Icon(
                    Icons.shopping_bag,
                    color: Colors.white,
                    size: 45,
                  );
                },
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MAVORA Marketplace',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Tempat bertemu penjual dan pembeli mahasiswa dalam satu aplikasi.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        const Text(
          'Semua yang kamu butuhkan',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),

        const SizedBox(height: 13),

        Row(
          children: [
            Expanded(
              child: aboutCard(
                Icons.location_on,
                'Produk lokal',
                'Temukan barang di wilayah terdekat.',
                const Color(0xFFEAF4FF),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: aboutCard(
                Icons.chat_bubble_outline,
                'Chat langsung',
                'Tanya detail produk kepada penjual.',
                const Color(0xFFEAF8F3),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: aboutCard(
                Icons.storefront,
                'Mulai berjualan',
                'Pasang dan kelola produk dengan mudah.',
                const Color(0xFFFFF4E8),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: aboutCard(
                Icons.notifications_none,
                'Info terbaru',
                'Pantau pesan dan aktivitas akunmu.',
                const Color(0xFFF4EDFF),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget sectionTitle(
    IconData icon,
    String title,
    String subtitle, {
    VoidCallback? onSeeAll,
  }) {
    return Row(
      children: [
        Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: homeLightBlue,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: homeBlue),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.grey, fontSize: 11),
              ),
            ],
          ),
        ),
        if (onSeeAll != null)
          TextButton(onPressed: onSeeAll, child: const Text('Lihat Semua')),
      ],
    );
  }

  Widget productCard(Map<String, dynamic> product, {double width = 165}) {
    final images = product['images'] as List<dynamic>? ?? [];
    final isSold = product['status'] == 'Terjual';

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      // Produk yang sudah terjual tetap terlihat pada daftar milik penjual.
      onTap: isSold ? null : () => bukaDetailProduk(product),
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade200),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 6,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (images.isNotEmpty)
                    Image(
                      image: mavoraImageProvider(images.first.toString()),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) {
                        return Container(
                          color: homeLightBlue,
                          child: const Icon(
                            Icons.broken_image_outlined,
                            color: homeBlue,
                            size: 50,
                          ),
                        );
                      },
                    )
                  else
                    Container(
                      color: product['color'] as Color,
                      child: Icon(
                        product['icon'] as IconData,
                        color: homeBlue,
                        size: 60,
                      ),
                    ),
                  if (isSold)
                    Container(
                      color: Colors.black26,
                      alignment: Alignment.center,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'TERJUAL',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (product['condition'] != null &&
                        product['condition'] != 'Tidak Memiliki Kondisi')
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: product['condition'] == 'Baru'
                              ? const Color(0xFFE8F8EF)
                              : const Color(0xFFEAF2FF),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          product['condition'].toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: product['condition'] == 'Baru'
                                ? Colors.green
                                : homeBlue,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    Text(
                      product['name'].toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      product['price'].toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFC94E24),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: Colors.redAccent,
                          size: 13,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            product['region'].toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget aboutCard(
    IconData icon,
    String title,
    String description,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: homeBlue, size: 25),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 5),
          Text(
            description,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 10,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget emptyMessage(String message) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: Text(message, style: const TextStyle(color: Colors.grey)),
      ),
    );
  }

  Widget buildStorePage() {
    final query = storeSearchController.text.trim().toLowerCase();
    final visibleStores = storeDirectory
        .where(
          (store) => (store['nama_toko'] ?? '')
              .toString()
              .toLowerCase()
              .contains(query),
        )
        .toList();
    return Scaffold(
      backgroundColor: homeBackground,
      appBar: AppBar(
        title: const Text(
          'Toko Mahasiswa',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: storeSearchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari nama toko...',
                prefixIcon: const Icon(Icons.search, color: homeBlue),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: visibleStores.isEmpty
                ? const Center(child: Text('Belum ada toko ditemukan.'))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    itemCount: visibleStores.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final store = visibleStores[i];
                      final id = store['id_toko'].toString();
                      final ownerId = store['id_mahasiswa'].toString();
                      final sellerProducts = products
                          .where(
                            (p) => p['id_mahasiswa']?.toString() == ownerId,
                          )
                          .toList();
                      final photo = (store['fotoToko'] ?? '').toString();
                      return Card(
                        color: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(12),
                          leading: CircleAvatar(
                            radius: 28,
                            backgroundColor: homeLightBlue,
                            backgroundImage: photo.isNotEmpty
                                ? mavoraImageProvider(photo)
                                : null,
                            child: photo.isEmpty
                                ? const Icon(Icons.storefront, color: homeBlue)
                                : null,
                          ),
                          title: Text(
                            store['nama_toko']?.toString() ?? 'Toko Mahasiswa',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${sellerProducts.length} produk tersedia',
                          ),
                          trailing: const Icon(
                            Icons.chevron_right,
                            color: homeBlue,
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PublicStoreProfilePage(
                                storeId: id,
                                onOpenProduct: bukaDetailProduk,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget buildSimplePage(IconData icon, String title, String description) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 65, color: homeBlue),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

// Detail produk penjual
class SellerProductDetailPage extends StatelessWidget {
  final Map<String, dynamic> product;
  final VoidCallback onEdit;

  const SellerProductDetailPage({
    super.key,
    required this.product,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final images = product['images'] as List<dynamic>? ?? [];
    final productStatus = (product['status'] ?? 'Tersedia').toString();
    final sold = productStatus == 'Terjual';
    final pendingModeration = productStatus == 'Menunggu Moderasi';
    return Scaffold(
      backgroundColor: homeBackground,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 390,
                backgroundColor: Colors.white,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.black87),
                  onPressed: () => Navigator.pop(context),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: images.isNotEmpty
                      ? Image(
                          image: mavoraImageProvider(images.first.toString()),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: homeLightBlue,
                            child: const Icon(Icons.broken_image, size: 60),
                          ),
                        )
                      : Container(
                          color: homeLightBlue,
                          child: Icon(
                            product['icon'] as IconData? ?? Icons.shopping_bag,
                            size: 100,
                            color: homeBlue,
                          ),
                        ),
                ),
              ),
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          _ownerBadge(
                            product['category']?.toString() ?? 'Lainnya',
                            homeLightBlue,
                            homeBlue,
                          ),
                          _ownerBadge(
                            product['condition']?.toString() ??
                                'Kondisi tidak diatur',
                            const Color(0xFFE9F8EF),
                            Colors.green,
                          ),
                          _ownerBadge(
                            productStatus,
                            sold
                                ? const Color(0xFFFCE8E8)
                                : pendingModeration
                                ? const Color(0xFFFFF4D8)
                                : const Color(0xFFE9F8EF),
                            sold
                                ? Colors.red
                                : pendingModeration
                                ? Colors.orange.shade800
                                : Colors.green,
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Text(
                        product['name']?.toString() ?? 'Produk',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        product['price']?.toString() ?? '-',
                        style: const TextStyle(
                          fontSize: 29,
                          color: Color(0xFFC94E24),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Divider(),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.access_time, color: Colors.grey),
                          const SizedBox(width: 8),
                          const Text(
                            'Produk MAVORA',
                            style: TextStyle(color: Colors.grey),
                          ),
                          const SizedBox(width: 20),
                          const Icon(
                            Icons.visibility_outlined,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            'Dilihat ${product['views'] ?? 0} kali',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(14, 0, 14, 110),
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.description_outlined, color: homeBlue),
                          SizedBox(width: 12),
                          Text(
                            'Deskripsi Produk',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        product['description']?.toString() ?? '-',
                        style: const TextStyle(height: 1.6),
                      ),
                      const SizedBox(height: 25),
                      const Divider(),
                      const SizedBox(height: 15),
                      const Text(
                        'Informasi Penjual',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: homeLightBlue,
                            child: Icon(Icons.person, color: homeBlue),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              product['seller']?.toString() ?? 'Toko Saya',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            color: Colors.redAccent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Lokasi COD: ${product['region'] ?? '-'}',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: SafeArea(
              child: SizedBox(
                height: 58,
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_note, size: 23),
                  label: const Text(
                    'Kelola Produk',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: homeBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(17),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ownerBadge(String text, Color bg, Color fg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      text,
      style: TextStyle(color: fg, fontWeight: FontWeight.bold, fontSize: 12),
    ),
  );
}

// Edit produk penjuak
class EditSellerProductPage extends StatefulWidget {
  final Map<String, dynamic> product;
  final Future<Map<String, dynamic>> Function(
    Map<String, dynamic>,
    List<String>,
  )
  onSave;
  final Future<void> Function() onDelete;
  const EditSellerProductPage({
    super.key,
    required this.product,
    required this.onSave,
    required this.onDelete,
  });
  @override
  State<EditSellerProductPage> createState() => _EditSellerProductPageState();
}

class _EditSellerProductPageState extends State<EditSellerProductPage> {
  final ImagePicker picker = ImagePicker();
  late final TextEditingController nameController;
  late final TextEditingController priceController;
  late final TextEditingController descriptionController;
  late List<String> images;
  late String category, condition, region, status;
  bool isSaving = false;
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
    final p = widget.product;
    nameController = TextEditingController(text: p['name']?.toString() ?? '');
    priceController = TextEditingController(text: p['price']?.toString() ?? '');
    descriptionController = TextEditingController(
      text: p['description']?.toString() ?? '',
    );
    images = List<String>.from(
      (p['images'] as List<dynamic>? ?? []).map((e) => e.toString()),
    );
    category = categories.contains(p['category'])
        ? p['category'].toString()
        : 'Lainnya';
    condition = p['condition']?.toString() ?? 'Bekas';
    region = p['region']?.toString() ?? 'Dompak';
    status = p['status']?.toString() ?? 'Tersedia';
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final rows = await MavoraDataService().loadCategories();
      if (!mounted || rows.isEmpty) return;
      final remote = rows
          .map((row) => row['nama_kategori'].toString())
          .toList();
      setState(() {
        categories = remote;
        if (!categories.contains(category)) category = categories.first;
      });
    } catch (error) {
      debugPrint('MAVORA edit product categories failed: $error');
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    priceController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  Future<void> addPhoto() async {
    if (images.length >= 5) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Maksimal 5 foto produk.')));
      return;
    }
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1400,
    );
    if (picked != null && mounted) setState(() => images.add(picked.path));
  }

  Future<void> save() async {
    if (isSaving) return;
    final parsedPrice =
        int.tryParse(priceController.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
        0;
    if (nameController.text.trim().isEmpty ||
        parsedPrice < 1000 ||
        descriptionController.text.trim().isEmpty ||
        images.isEmpty ||
        images.length > 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Nama, deskripsi, harga minimal Rp1.000, dan 1–5 foto produk wajib tersedia.',
          ),
        ),
      );
      return;
    }
    if (ProductPolicy.prohibitedTermIn(
          nameController.text,
          descriptionController.text,
        ) !=
        null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Produk tidak dapat diperbarui karena memuat kata atau barang yang dilarang.',
          ),
        ),
      );
      return;
    }
    final updated = <String, dynamic>{
      ...widget.product,
      'name': nameController.text.trim(),
      'price': priceController.text.trim(),
      'description': descriptionController.text.trim(),
      'category': category,
      'condition': condition,
      'region': region,
      'status': status,
    };
    setState(() => isSaving = true);
    try {
      final saved = await widget.onSave(updated, List<String>.from(images));
      widget.product
        ..clear()
        ..addAll(saved);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Produk gagal diperbarui: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: homeBackground,
    appBar: AppBar(
      backgroundColor: homeBlue,
      foregroundColor: Colors.white,
      title: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Edit Produk', style: TextStyle(fontWeight: FontWeight.bold)),
          Text(
            'Perbarui informasi produkmu',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Hapus produk',
          onPressed: isSaving ? null : widget.onDelete,
          icon: const Icon(Icons.delete_outline, color: Colors.white),
        ),
        TextButton(
          onPressed: isSaving ? null : save,
          child: const Text(
            'Simpan',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _section(
          'Foto Produk',
          'Maksimal 5 foto • foto pertama jadi sampul',
          Icons.photo_library_outlined,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (int i = 0; i < images.length; i++)
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image(
                            image: mavoraImageProvider(images[i]),
                            width: 130,
                            height: 145,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              width: 130,
                              height: 145,
                              color: Colors.black12,
                              child: const Icon(Icons.broken_image),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 4,
                          top: 4,
                          child: IconButton(
                            onPressed: () => setState(() => images.removeAt(i)),
                            icon: const CircleAvatar(
                              radius: 15,
                              backgroundColor: Colors.black54,
                              child: Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 17,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: addPhoto,
                icon: const Icon(Icons.add),
                label: const Text('Tambah Foto Lainnya'),
              ),
            ],
          ),
        ),
        _section(
          'Status Produk',
          'Atur apakah produk masih tersedia',
          Icons.storefront_outlined,
          Row(
            children: [
              Expanded(child: _statusChoice('Tersedia')),
              const SizedBox(width: 8),
              Expanded(child: _statusChoice('Terjual')),
            ],
          ),
        ),
        _section(
          'Informasi Produk',
          'Nama dan harga yang akan ditampilkan',
          Icons.info_outline,
          Column(
            children: [
              _field(nameController, 'Nama Produk'),
              const SizedBox(height: 14),
              _field(priceController, 'Harga'),
            ],
          ),
        ),
        _section(
          'Kategori & Kondisi',
          'Pastikan klasifikasi produk sudah tepat',
          Icons.layers_outlined,
          Column(
            children: [
              _dropdown(
                'Kategori',
                category,
                categories,
                (v) => setState(() => category = v!),
              ),
              const SizedBox(height: 14),
              _dropdown('Kondisi', condition, const [
                'Baru',
                'Bekas Seperti Baru',
                'Bekas Kondisi Baik',
                'Bekas Mulus',
                'Bekas',
                'Tidak Memiliki Kondisi',
              ], (v) => setState(() => condition = v!)),
            ],
          ),
        ),
        _section(
          'Lokasi',
          'Tentukan area pertemuan atau COD',
          Icons.location_on_outlined,
          _dropdown('Lokasi COD', region, const [
            'Dompak',
            'Senggarang',
            'Di Rumah',
          ], (v) => setState(() => region = v!)),
        ),
        _section(
          'Deskripsi',
          'Perbarui detail dan kondisi produk',
          Icons.description_outlined,
          TextField(
            controller: descriptionController,
            maxLines: 5,
            maxLength: 1000,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Tulis deskripsi produk...',
            ),
          ),
        ),
        const SizedBox(height: 25),
      ],
    ),
  );

  Widget _section(String title, String subtitle, IconData icon, Widget child) =>
      Container(
        margin: const EdgeInsets.only(bottom: 13),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: homeLightBlue,
                  child: Icon(icon, color: homeBlue),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            child,
          ],
        ),
      );
  Widget _field(TextEditingController c, String label) => TextField(
    controller: c,
    decoration: InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
    ),
  );
  Widget _dropdown(
    String label,
    String value,
    List<String> options,
    ValueChanged<String?> changed,
  ) => DropdownButtonFormField<String>(
    initialValue: options.contains(value) ? value : options.first,
    decoration: InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
    ),
    items: options
        .map((v) => DropdownMenuItem(value: v, child: Text(v)))
        .toList(),
    onChanged: changed,
  );
  Widget _statusChoice(String value) {
    final selected = status == value;
    final accent = value == 'Terjual' ? Colors.red : Colors.green;
    final tint = value == 'Terjual'
        ? const Color(0xFFFCE8E8)
        : const Color(0xFFEAF5EC);
    final icon = value == 'Terjual'
        ? Icons.lock_outline
        : Icons.check_circle_outline;
    return OutlinedButton(
      onPressed: () => setState(() => status = value),
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? tint : Colors.white,
        foregroundColor: selected ? accent : Colors.black87,
        side: BorderSide(
          color: selected ? accent : Colors.black12,
          width: selected ? 2 : 1,
        ),
        padding: const EdgeInsets.symmetric(vertical: 18),
      ),
      child: Column(
        children: [
          Icon(icon),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

// Detail produk

class ProductDetailPage extends StatefulWidget {
  final Map<String, dynamic> product;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final List<Map<String, dynamic>> sellerProducts;
  final ValueChanged<Map<String, dynamic>> onOpenSellerProduct;
  final VoidCallback onOpenSellerStore;

  const ProductDetailPage({
    super.key,
    required this.product,
    required this.isFavorite,
    required this.onToggleFavorite,
    this.sellerProducts = const [],
    required this.onOpenSellerProduct,
    required this.onOpenSellerStore,
  });

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  late bool favorite;
  final PageController pageController = PageController();
  int currentImage = 0;

  @override
  void initState() {
    super.initState();
    favorite = widget.isFavorite;
  }

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }

  Future<void> bukaWhatsApp() async {
    final nomor = (widget.product['sellerWhatsapp'] ?? '')
        .toString()
        .replaceAll(RegExp(r'[^0-9]'), '');

    if (nomor.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nomor WhatsApp penjual belum tersedia.')),
      );
      return;
    }

    String nomorInternasional = nomor;

    if (nomorInternasional.startsWith('0')) {
      nomorInternasional = '62${nomorInternasional.substring(1)}';
    } else if (nomorInternasional.startsWith('8')) {
      nomorInternasional = '62$nomorInternasional';
    }

    final namaProduk = widget.product['name'] ?? 'produk';
    final hargaProduk = widget.product['price']?.toString() ?? '-';
    final linkProduk =
        'https://mavora-share.mavora-fikirestu49.workers.dev/?id=${Uri.encodeComponent(widget.product['id']?.toString() ?? '')}';
    final pesan =
        'Halo kak, saya tertarik dengan produk $namaProduk.\n'
        'Harga: $hargaProduk\n'
        'Link produk: $linkProduk\n'
        'Apakah produknya masih tersedia?';

    final url = Uri.parse(
      'https://wa.me/$nomorInternasional?text=${Uri.encodeComponent(pesan)}',
    );

    try {
      final berhasil = await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
      );

      if (!berhasil && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka WhatsApp.')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Gagal membuka WhatsApp.')));
    }
  }

  Future<void> _bagikanProduk() async {
    final product = widget.product;
    final nama = product['name']?.toString() ?? 'Produk MAVORA';
    final harga = product['price']?.toString() ?? '-';
    final productId = product['id']?.toString() ?? '';
    if (productId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Link produk belum tersedia.')),
      );
      return;
    }

    final shareUrl =
        'https://mavora-share.mavora-fikirestu49.workers.dev/?id=${Uri.encodeComponent(productId)}';
    final message = '$nama • $harga\nLihat produk di MAVORA:\n$shareUrl';
    final gambar = ((product['images'] as List?)?.isNotEmpty ?? false)
        ? (product['images'] as List).first.toString()
        : '';

    try {
      if (gambar.startsWith('https://') || gambar.startsWith('http://')) {
        final client = HttpClient();
        try {
          final request = await client.getUrl(Uri.parse(gambar));
          final response = await request.close();
          if (response.statusCode == HttpStatus.ok) {
            final bytes = await response.fold<List<int>>(<int>[], (
              previous,
              chunk,
            ) {
              previous.addAll(chunk);
              return previous;
            });
            final isPng = gambar
                .toLowerCase()
                .split('?')
                .first
                .endsWith('.png');
            final extension = isPng ? 'png' : 'jpg';
            final file = File(
              '${Directory.systemTemp.path}/mavora_product_$productId.$extension',
            );
            await file.writeAsBytes(bytes, flush: true);
            await SharePlus.instance.share(
              ShareParams(
                files: [
                  XFile(
                    file.path,
                    mimeType: isPng ? 'image/png' : 'image/jpeg',
                  ),
                ],
                text: message,
                subject: 'Produk MAVORA - $nama',
              ),
            );
            return;
          }
        } finally {
          client.close(force: true);
        }
      }
      await SharePlus.instance.share(
        ShareParams(text: message, subject: 'Produk MAVORA - $nama'),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produk belum dapat dibagikan. Coba lagi.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final images = product['images'] as List<dynamic>? ?? [];

    return Scaffold(
      backgroundColor: homeBackground,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 440,
                  child: Stack(
                    children: [
                      PageView.builder(
                        controller: pageController,
                        itemCount: images.isEmpty ? 1 : images.length,
                        onPageChanged: (index) {
                          setState(() => currentImage = index);
                        },
                        itemBuilder: (context, index) {
                          if (images.isEmpty) {
                            return Container(
                              color: homeLightBlue,
                              child: Icon(
                                product['icon'] as IconData? ??
                                    Icons.shopping_bag,
                                color: homeBlue,
                                size: 110,
                              ),
                            );
                          }

                          return Image(
                            image: mavoraImageProvider(
                              images[index].toString(),
                            ),
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) {
                              return const Center(
                                child: Icon(
                                  Icons.broken_image,
                                  size: 60,
                                  color: Colors.grey,
                                ),
                              );
                            },
                          );
                        },
                      ),
                      Positioned(
                        top: 45,
                        left: 18,
                        child: _circleButton(
                          Icons.arrow_back,
                          () => Navigator.pop(context),
                        ),
                      ),
                      Positioned(
                        top: 45,
                        right: 18,
                        child: Row(
                          children: [
                            _circleButton(
                              favorite ? Icons.favorite : Icons.favorite_border,
                              () {
                                setState(() => favorite = !favorite);
                                widget.onToggleFavorite();
                              },
                              color: favorite ? Colors.red : homeBlue,
                            ),
                            const SizedBox(width: 10),
                            _circleButton(Icons.share, _bagikanProduk),
                          ],
                        ),
                      ),
                      if (images.length > 1)
                        Positioned(
                          bottom: 20,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 15,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${currentImage + 1} / ${images.length}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Transform.translate(
                  offset: const Offset(0, -15),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(22, 25, 22, 25),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            _badge(
                              product['category'].toString(),
                              homeLightBlue,
                              homeBlue,
                            ),
                            _badge(
                              product['condition'].toString(),
                              const Color(0xFFE9F8EF),
                              Colors.green,
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Text(
                          product['name'].toString(),
                          style: const TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          product['price'].toString(),
                          style: const TextStyle(
                            color: Color(0xFFC94E24),
                            fontSize: 29,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 23),
                        const Divider(),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(
                              Icons.access_time,
                              color: Colors.grey,
                              size: 19,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Produk MAVORA',
                              style: TextStyle(color: Colors.grey),
                            ),
                            const SizedBox(width: 22),
                            const Icon(
                              Icons.visibility_outlined,
                              color: Colors.grey,
                              size: 19,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              'Dilihat ${product['views'] ?? 0} kali',
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(15, 0, 15, 20),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.description_outlined, color: homeBlue),
                          SizedBox(width: 12),
                          Text(
                            'Deskripsi Produk',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        product['description'].toString(),
                        style: const TextStyle(height: 1.7, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(15, 0, 15, 110),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Informasi Penjual',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: widget.onOpenSellerStore,
                          borderRadius: BorderRadius.circular(14),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 27,
                                  backgroundColor: homeLightBlue,
                                  backgroundImage:
                                      (product['sellerPhoto'] ?? '')
                                          .toString()
                                          .isNotEmpty
                                      ? mavoraImageProvider(
                                          product['sellerPhoto'].toString(),
                                        )
                                      : null,
                                  child:
                                      (product['sellerPhoto'] ?? '')
                                          .toString()
                                          .isEmpty
                                      ? const Icon(
                                          Icons.storefront,
                                          color: homeBlue,
                                          size: 30,
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 13),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        product['seller']?.toString() ??
                                            'Penjual MAVORA',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      const Text(
                                        'Lihat profil toko',
                                        style: TextStyle(
                                          color: homeBlue,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right,
                                  color: homeBlue,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            color: Colors.redAccent,
                          ),
                          const SizedBox(width: 9),
                          Text('Lokasi COD: ${product['region']}'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            left: 15,
            right: 15,
            bottom: 15,
            child: SafeArea(
              child: Row(
                children: [
                  //  Tanya produk
                  Expanded(
                    flex: 3,
                    child: SizedBox(
                      height: 58,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          try {
                            final chat = await MavoraDataService()
                                .openOrCreateConversation(product);
                            if (!context.mounted) return;
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ChatConversationPage(chat: chat),
                              ),
                            );
                          } catch (error) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  product['id_mahasiswa']?.toString() ==
                                          MavoraDataService().currentUserId
                                      ? 'Ini produk toko kamu sendiri. Kamu tidak perlu mengirim chat ke akunmu.'
                                      : 'Chat belum dapat dibuka. Coba beberapa saat lagi.',
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.chat_bubble_outline, size: 21),
                        label: const Text('Tanya Produk'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: homeBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  // WhatsApp
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 58,
                      child: ElevatedButton(
                        onPressed: bukaWhatsApp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF25D366),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: const BorderSide(
                              color: Color(0xFF25D366),
                              width: 1.2,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(
                              'assets/images/whatsapp_logo.png',
                              width: 30,
                              height: 30,
                            ),
                            const SizedBox(width: 3),
                            const Text(
                              'WhatsApp',
                              style: TextStyle(
                                color: Color(0xFF25D366),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleButton(
    IconData icon,
    VoidCallback onTap, {
    Color color = homeBlue,
  }) {
    return CircleAvatar(
      backgroundColor: Colors.white.withValues(alpha: 0.95),
      radius: 24,
      child: IconButton(
        onPressed: onTap,
        icon: Icon(icon, color: color),
      ),
    );
  }

  Widget _badge(String text, Color background, Color foreground) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: foreground,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}

class BrowseProductsPage extends StatefulWidget {
  final List<Map<String, dynamic>> products;
  final List<String> categories;
  final Map<String, IconData> categoryIcons;
  final String initialCategory;
  final Set<String> favoriteProducts;
  final Function(Map<String, dynamic>) onToggleFavorite;
  final Function(Map<String, dynamic>) onOpenProduct;

  const BrowseProductsPage({
    super.key,
    required this.products,
    required this.categories,
    required this.categoryIcons,
    required this.initialCategory,
    required this.favoriteProducts,
    required this.onToggleFavorite,
    required this.onOpenProduct,
  });

  @override
  State<BrowseProductsPage> createState() => _BrowseProductsPageState();
}

class _BrowseProductsPageState extends State<BrowseProductsPage> {
  late String selectedCategory;
  String selectedCondition = 'Semua kondisi';
  String selectedSort = 'Terbaru';

  @override
  void initState() {
    super.initState();
    selectedCategory = widget.initialCategory;
  }

  int _priceValue(Map<String, dynamic> product) {
    final raw = product['price']?.toString() ?? '';
    return int.tryParse(raw.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  }

  List<Map<String, dynamic>> get visibleProducts {
    final result = widget.products.where((product) {
      if (product['status'] != 'Tersedia') return false;
      final categoryMatch =
          selectedCategory == 'Semua' ||
          product['category']?.toString() == selectedCategory;
      final condition = product['condition']?.toString() ?? '';
      final conditionMatch =
          selectedCondition == 'Semua kondisi' ||
          condition == selectedCondition ||
          (selectedCondition == 'Bekas' && condition.startsWith('Bekas'));
      return categoryMatch && conditionMatch;
    }).toList();

    if (selectedSort == 'Harga Terendah') {
      result.sort((a, b) => _priceValue(a).compareTo(_priceValue(b)));
    } else if (selectedSort == 'Harga Termahal') {
      result.sort((a, b) => _priceValue(b).compareTo(_priceValue(a)));
    }
    return result;
  }

  bool get hasCategoryFilter => selectedCategory != 'Semua';

  Future<void> _showFilters() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetContext) {
        Widget filterRow({
          required IconData icon,
          required String title,
          required String subtitle,
          required VoidCallback onTap,
        }) {
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 3,
            ),
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: homeLightBlue,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: homeBlue, size: 21),
            ),
            title: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            subtitle: Text(
              subtitle,
              style: const TextStyle(color: Colors.grey, fontSize: 11),
            ),
            trailing: const Icon(Icons.chevron_right, color: Colors.grey),
            onTap: onTap,
          );
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(height: 12),
                if (selectedCategory != 'Semua' ||
                    selectedCondition != 'Semua kondisi' ||
                    selectedSort != 'Terbaru')
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () {
                        setState(() {
                          selectedCategory = 'Semua';
                          selectedCondition = 'Semua kondisi';
                          selectedSort = 'Terbaru';
                        });
                        Navigator.pop(sheetContext);
                      },
                      icon: const Icon(Icons.refresh, size: 17),
                      label: const Text('Reset'),
                    ),
                  ),
                filterRow(
                  icon: Icons.grid_view_rounded,
                  title: 'Kategori',
                  subtitle: selectedCategory == 'Semua'
                      ? 'Temukan produk sesuai kategori'
                      : selectedCategory,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showCategoryPicker();
                  },
                ),
                filterRow(
                  icon: Icons.sell_outlined,
                  title: 'Kondisi',
                  subtitle: selectedCondition == 'Semua kondisi'
                      ? 'Semua kondisi'
                      : selectedCondition,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showConditionPicker();
                  },
                ),
                filterRow(
                  icon: Icons.sort,
                  title: 'Urutkan',
                  subtitle: selectedSort == 'Terbaru'
                      ? 'Atur urutan produk yang ditampilkan'
                      : selectedSort,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showSortPicker();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showCategoryPicker() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final allCategories = ['Semua', ...widget.categories];
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                14,
                10,
                14,
                16 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.72,
                child: Column(
                  children: [
                    Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: homeLightBlue,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(
                            Icons.category_outlined,
                            color: homeBlue,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pilih Kategori',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Temukan produk sesuai kategori',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (selectedCategory != 'Semua')
                          TextButton(
                            onPressed: () {
                              setState(() => selectedCategory = 'Semua');
                              Navigator.pop(sheetContext);
                            },
                            child: const Text('Reset'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: GridView.builder(
                        itemCount: allCategories.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              crossAxisSpacing: 9,
                              mainAxisSpacing: 10,
                              childAspectRatio: 0.78,
                            ),
                        itemBuilder: (context, index) {
                          final category = allCategories[index];
                          final selected = selectedCategory == category;
                          final icon = category == 'Semua'
                              ? Icons.grid_view_rounded
                              : (widget.categoryIcons[category] ??
                                    Icons.category_outlined);
                          return InkWell(
                            borderRadius: BorderRadius.circular(15),
                            onTap: () {
                              setState(() => selectedCategory = category);
                              Navigator.pop(sheetContext);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: selected
                                    ? homeLightBlue.withValues(alpha: 0.45)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: selected
                                      ? homeBlue
                                      : Colors.grey.shade200,
                                  width: selected ? 1.5 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Container(
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: homeLightBlue.withValues(
                                          alpha: 0.65,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        icon,
                                        color: homeBlue,
                                        size: 27,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    category,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: selected
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showConditionPicker() async {
    const conditions = [
      'Baru',
      'Bekas',
      'Bekas Seperti Baru',
      'Bekas Kondisi Baik',
      'Bekas Mulus',
    ];
    String temporary = selectedCondition;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: homeLightBlue,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.inventory_2_outlined,
                        color: homeBlue,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kondisi Produk',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Pilih satu kondisi produk',
                            style: TextStyle(color: Colors.grey, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ...conditions.map((condition) {
                  final selected = temporary == condition;
                  final icon = condition == 'Baru'
                      ? Icons.fiber_new_outlined
                      : condition == 'Bekas'
                      ? Icons.inventory_2_outlined
                      : condition == 'Bekas Seperti Baru'
                      ? Icons.auto_awesome
                      : condition == 'Bekas Kondisi Baik'
                      ? Icons.thumb_up_alt_outlined
                      : Icons.verified_outlined;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: selected ? homeBlue : Colors.grey.shade200,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      color: selected
                          ? homeLightBlue.withValues(alpha: 0.3)
                          : Colors.white,
                    ),
                    child: ListTile(
                      leading: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(icon, color: homeBlue, size: 20),
                      ),
                      title: Text(
                        condition,
                        style: const TextStyle(fontSize: 13),
                      ),
                      trailing: Icon(
                        selected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: selected ? homeBlue : Colors.grey.shade400,
                      ),
                      onTap: () => setSheetState(() => temporary = condition),
                    ),
                  );
                }),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() => selectedCondition = 'Semua kondisi');
                          Navigator.pop(sheetContext);
                        },
                        child: const Text('Tampilkan Semua'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: homeBlue,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          setState(() => selectedCondition = temporary);
                          Navigator.pop(sheetContext);
                        },
                        child: const Text('Terapkan'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showSortPicker() async {
    const sorts = ['Terbaru', 'Harga Terendah', 'Harga Termahal'];
    String temporary = selectedSort;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: homeLightBlue,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(Icons.sort, color: homeBlue),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Urutkan Berdasarkan',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Atur urutan produk yang ditampilkan',
                            style: TextStyle(color: Colors.grey, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ...sorts.map((sort) {
                  final selected = temporary == sort;
                  final icon = sort == 'Terbaru'
                      ? Icons.access_time
                      : sort == 'Harga Terendah'
                      ? Icons.arrow_downward
                      : Icons.arrow_upward;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: selected
                          ? homeLightBlue.withValues(alpha: 0.35)
                          : Colors.white,
                      border: Border.all(
                        color: selected ? homeBlue : Colors.grey.shade200,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ListTile(
                      leading: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(icon, color: homeBlue),
                      ),
                      title: Text(
                        sort,
                        style: TextStyle(
                          fontWeight: selected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                      trailing: Icon(
                        selected ? Icons.check_circle : Icons.radio_button_off,
                        color: selected ? homeBlue : Colors.grey.shade400,
                      ),
                      onTap: () => setSheetState(() => temporary = sort),
                    ),
                  );
                }),
                const SizedBox(height: 5),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: homeBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {
                      setState(() => selectedSort = temporary);
                      Navigator.pop(sheetContext);
                    },
                    child: const Text('Terapkan Urutan'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = visibleProducts;
    return Scaffold(
      backgroundColor: homeBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        title: Row(
          children: [
            Expanded(
              child: Text(
                selectedCategory == 'Semua' ? 'Semua Produk' : selectedCategory,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton.icon(
              onPressed: _showFilters,
              icon: const Icon(Icons.tune, color: homeBlue, size: 20),
              label: const Text(
                'Filter',
                style: TextStyle(color: homeBlue, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(15, 0, 15, 13),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${list.length} produk ditemukan',
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text('Produk tidak ditemukan.'))
                : GridView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: list.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.72,
                        ),
                    itemBuilder: (context, index) {
                      final product = list[index];
                      final images = product['images'] as List<dynamic>? ?? [];
                      final sold = product['status'] == 'Terjual';
                      return InkWell(
                        onTap: sold
                            ? null
                            : () => widget.onOpenProduct(product),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    if (images.isNotEmpty)
                                      Image(
                                        image: mavoraImageProvider(
                                          images.first.toString(),
                                        ),
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Container(
                                          color: homeLightBlue,
                                          child: const Icon(
                                            Icons.broken_image,
                                            color: homeBlue,
                                          ),
                                        ),
                                      )
                                    else
                                      Container(
                                        color: product['color'] is Color
                                            ? product['color'] as Color
                                            : homeLightBlue,
                                        child: Icon(
                                          product['icon'] is IconData
                                              ? product['icon'] as IconData
                                              : Icons.shopping_bag,
                                          color: homeBlue,
                                          size: 55,
                                        ),
                                      ),
                                    if (sold)
                                      Container(
                                        color: Colors.black26,
                                        alignment: Alignment.center,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 13,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.red,
                                            borderRadius: BorderRadius.circular(
                                              9,
                                            ),
                                          ),
                                          child: const Text(
                                            'TERJUAL',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(9),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product['name']?.toString() ?? 'Produk',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      product['price']?.toString() ?? '-',
                                      style: const TextStyle(
                                        color: homeBlue,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.location_on,
                                          color: Colors.redAccent,
                                          size: 13,
                                        ),
                                        const SizedBox(width: 3),
                                        Expanded(
                                          child: Text(
                                            product['region']?.toString() ??
                                                '-',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.grey,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// Search produk
class SearchProductsPage extends StatefulWidget {
  final List<Map<String, dynamic>> products;
  final List<String> categories;
  final Map<String, IconData> categoryIcons;
  final Set<String> favoriteProducts;
  final Function(Map<String, dynamic>) onToggleFavorite;
  final Function(Map<String, dynamic>) onOpenProduct;
  final Function(String) onSelectCategory;

  const SearchProductsPage({
    super.key,
    required this.products,
    required this.categories,
    required this.categoryIcons,
    required this.favoriteProducts,
    required this.onToggleFavorite,
    required this.onOpenProduct,
    required this.onSelectCategory,
  });

  @override
  State<SearchProductsPage> createState() => _SearchProductsPageState();
}

class _SearchProductsPageState extends State<SearchProductsPage> {
  final TextEditingController controller = TextEditingController();
  final List<String> recentSearches = [];

  static const List<String> popularSearches = [
    'hp',
    'helm',
    'sepeda',
    'sepatu',
    'ip',
    'tv',
    'gitar',
  ];

  static const String _recentSearchesKey = 'mavora_recent_searches';

  @override
  void initState() {
    super.initState();
    _loadRecentSearches();
  }

  Future<void> _loadRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_recentSearchesKey) ?? <String>[];
    if (!mounted) return;
    setState(() {
      recentSearches
        ..clear()
        ..addAll(saved);
    });
  }

  Future<void> _saveRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentSearchesKey, recentSearches);
  }

  void _addRecentSearch(String value) {
    final query = value.trim();
    if (query.isEmpty) return;

    setState(() {
      recentSearches.removeWhere(
        (item) => item.toLowerCase() == query.toLowerCase(),
      );
      recentSearches.insert(0, query);
      if (recentSearches.length > 8) {
        recentSearches.removeLast();
      }
    });
    _saveRecentSearches();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get results {
    final q = controller.text.trim().toLowerCase();
    if (q.isEmpty) return [];
    return widget.products.where((p) {
      if (p['status'] != 'Tersedia') return false;
      final name = p['name']?.toString().toLowerCase() ?? '';
      final category = p['category']?.toString().toLowerCase() ?? '';
      return name.contains(q) || category.contains(q);
    }).toList();
  }

  void searchFor(String value) {
    final query = value.trim();
    if (query.isEmpty) return;

    _addRecentSearch(query);
    controller.text = query;
    controller.selection = TextSelection.collapsed(
      offset: controller.text.length,
    );
    FocusScope.of(context).unfocus();
  }

  Future<void> hapusRiwayatPencarian() async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hapus Riwayat Pencarian?'),
        content: const Text(
          'Semua riwayat pencarian akan dihapus. Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: homeBlue,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi == true && mounted) {
      setState(() => recentSearches.clear());
      await _saveRecentSearches();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Riwayat pencarian berhasil dihapus.')),
      );
    }
  }

  void submitSearch(String value) {
    final query = value.trim();
    if (query.isEmpty) return;
    _addRecentSearch(query);
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final searching = controller.text.trim().isNotEmpty;
    final found = results;
    return Scaffold(
      backgroundColor: homeBackground,
      appBar: AppBar(
        backgroundColor: homeBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.black87, fontSize: 14),
          textInputAction: TextInputAction.search,
          onChanged: (_) => setState(() {}),
          onSubmitted: submitSearch,
          decoration: InputDecoration(
            hintText: 'Cari produk...',
            hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
            filled: true,
            fillColor: Colors.white,
            prefixIcon: const Icon(Icons.search, color: homeBlue),
            suffixIcon: IconButton(
              onPressed: () {
                controller.clear();
                setState(() {});
              },
              icon: const Icon(Icons.close, color: Colors.grey),
            ),
            contentPadding: EdgeInsets.zero,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 22),
        children: [
          _searchSection(
            icon: Icons.history,
            title: 'Riwayat Pencarian',
            subtitle: 'Temukan kembali pencarian sebelumnya',
            trailing: recentSearches.isNotEmpty
                ? TextButton(
                    onPressed: hapusRiwayatPencarian,
                    style: TextButton.styleFrom(
                      foregroundColor: homeBlue,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Hapus'),
                  )
                : null,
            child: recentSearches.isEmpty
                ? const Text(
                    'Belum ada riwayat. Pencarian Anda akan tampil di sini.',
                    style: TextStyle(color: Colors.grey, fontSize: 11),
                  )
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: recentSearches
                        .map(
                          (term) => ActionChip(
                            avatar: const Icon(Icons.history, size: 15),
                            label: Text(term),
                            onPressed: () => searchFor(term),
                          ),
                        )
                        .toList(),
                  ),
          ),
          if (searching) ...[
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${found.length} produk ditemukan',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ),
                  const Icon(Icons.tune, color: homeBlue, size: 17),
                  const SizedBox(width: 5),
                  const Text(
                    'Hasil pencarian',
                    style: TextStyle(
                      color: homeBlue,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (found.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 34,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.search_off, color: Colors.grey, size: 42),
                    SizedBox(height: 10),
                    Text(
                      'Produk tidak ditemukan.',
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Coba kata kunci lain.',
                      style: TextStyle(color: Colors.grey, fontSize: 11),
                    ),
                  ],
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: found.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.72,
                ),
                itemBuilder: (context, index) {
                  return _searchProductCard(found[index]);
                },
              ),
          ],
          if (!searching) ...[
            const SizedBox(height: 10),
            _searchSection(
              icon: Icons.local_fire_department,
              title: 'Pencarian Populer',
              subtitle: 'Sedang banyak dicari di sekitar Anda',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: popularSearches
                    .map(
                      (term) => ActionChip(
                        avatar: const Icon(Icons.north_east, size: 14),
                        label: Text(term),
                        onPressed: () => searchFor(term),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 10),
            _searchSection(
              icon: Icons.grid_view,
              title: 'Semua Kategori',
              subtitle: 'Jelajahi produk berdasarkan kategori',
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: widget.categories.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.82,
                ),
                itemBuilder: (context, index) {
                  final category = widget.categories[index];
                  final icon = widget.categoryIcons[category] ?? Icons.category;
                  return InkWell(
                    onTap: () {
                      Navigator.pop(context);
                      widget.onSelectCategory(category);
                    },
                    borderRadius: BorderRadius.circular(13),
                    child: Column(
                      children: [
                        Expanded(
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: homeLightBlue.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(icon, color: homeBlue, size: 27),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          category,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _searchProductCard(Map<String, dynamic> product) {
    final images = product['images'] as List<dynamic>? ?? [];
    final imagePath = images.isNotEmpty ? images.first.toString() : null;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => widget.onOpenProduct(product),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 7,
              child: SizedBox(
                width: double.infinity,
                child: imagePath != null
                    ? Image(
                        image: mavoraImageProvider(imagePath),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            _searchProductPlaceholder(product),
                      )
                    : _searchProductPlaceholder(product),
              ),
            ),
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(9, 7, 9, 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      product['name']?.toString() ?? 'Produk',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      product['price']?.toString() ?? '-',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: homeBlue,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: Colors.redAccent,
                          size: 12,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            product['region']?.toString() ?? '-',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _searchProductPlaceholder(Map<String, dynamic> product) {
    return Container(
      color: product['color'] is Color
          ? product['color'] as Color
          : homeLightBlue,
      alignment: Alignment.center,
      child: Icon(
        product['icon'] is IconData
            ? product['icon'] as IconData
            : Icons.shopping_bag_outlined,
        color: homeBlue,
        size: 54,
      ),
    );
  }

  Widget _searchSection({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: homeLightBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: homeBlue, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

// Notifikasi dari Supabase Realtime.
class MavoraNotificationsPage extends StatefulWidget {
  const MavoraNotificationsPage({super.key});

  @override
  State<MavoraNotificationsPage> createState() =>
      _MavoraNotificationsPageState();
}

class _MavoraNotificationsPageState extends State<MavoraNotificationsPage> {
  final MavoraDataService dataService = MavoraDataService();
  late final Stream<List<Map<String, dynamic>>> _notificationsStream;

  @override
  void initState() {
    super.initState();
    _notificationsStream = dataService.streamNotifications();
  }

  String _formatTime(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) return '';
    final now = DateTime.now();
    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  IconData _iconFor(String type) {
    final normalized = type.toLowerCase();
    if (normalized.contains('pesan') || normalized.contains('chat')) {
      return Icons.chat_bubble_outline;
    }
    if (normalized.contains('produk')) return Icons.inventory_2_outlined;
    if (normalized.contains('pesanan')) return Icons.receipt_long_outlined;
    return Icons.notifications_none;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: homeBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        title: const Text(
          'Notifikasi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _notificationsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Notifikasi gagal dimuat: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = snapshot.data!;
          if (rows.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 86,
                      height: 86,
                      decoration: BoxDecoration(
                        color: homeLightBlue,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: const Icon(
                        Icons.notifications_none,
                        color: homeBlue,
                        size: 45,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Belum Ada Notifikasi',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Pemberitahuan aktivitas akun dan produk akan muncul di sini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, height: 1.5),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(14),
            itemCount: rows.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final row = rows[index];
              final read = row['dibaca_pada'] != null;
              return Material(
                color: read
                    ? Colors.white
                    : homeLightBlue.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(
                      _iconFor((row['jenis'] ?? '').toString()),
                      color: homeBlue,
                    ),
                  ),
                  title: Text(
                    (row['judul'] ?? 'Notifikasi').toString(),
                    style: TextStyle(
                      fontWeight: read ? FontWeight.w500 : FontWeight.bold,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text((row['isi'] ?? '').toString()),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _formatTime(row['dibuat_pada']),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                      if (!read)
                        const Padding(
                          padding: EdgeInsets.only(top: 7),
                          child: CircleAvatar(
                            radius: 4,
                            backgroundColor: homeBlue,
                          ),
                        ),
                    ],
                  ),
                  onTap: read
                      ? null
                      : () async {
                          try {
                            await dataService.markNotificationRead(
                              row['id_notifikasi'].toString(),
                            );
                          } catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Notifikasi gagal ditandai dibaca: $error',
                                  ),
                                ),
                              );
                            }
                          }
                        },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class PublicStoreProfilePage extends StatefulWidget {
  final String storeId;
  final ValueChanged<Map<String, dynamic>> onOpenProduct;

  const PublicStoreProfilePage({
    super.key,
    required this.storeId,
    required this.onOpenProduct,
  });

  @override
  State<PublicStoreProfilePage> createState() => _PublicStoreProfilePageState();
}

class _PublicStoreProfilePageState extends State<PublicStoreProfilePage> {
  final MavoraDataService service = MavoraDataService();
  Map<String, dynamic>? store;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await service.loadPublicStoreProfile(widget.storeId);
      if (!mounted) return;
      setState(() {
        store = result;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = store;
    final products = (data?['products'] as List<Map<String, dynamic>>?) ?? [];
    final photo = data?['fotoToko']?.toString() ?? '';
    return Scaffold(
      backgroundColor: homeBackground,
      appBar: AppBar(
        title: const Text('Profil Toko'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : data == null
          ? const Center(child: Text('Profil toko tidak dapat dimuat.'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 42,
                        backgroundColor: homeLightBlue,
                        backgroundImage: photo.isNotEmpty
                            ? mavoraImageProvider(photo)
                            : null,
                        child: photo.isEmpty
                            ? const Icon(
                                Icons.storefront,
                                size: 38,
                                color: homeBlue,
                              )
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        data['nama_toko']?.toString() ?? 'Toko MAVORA',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (data['username']?.toString().trim().isNotEmpty ??
                                false)
                            ? '@${data['username']}'
                            : (data['namaPenjual']
                                      ?.toString()
                                      .trim()
                                      .isNotEmpty ??
                                  false)
                            ? data['namaPenjual'].toString()
                            : '@mahasiswa',
                        style: const TextStyle(color: homeBlue),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        '${products.length} produk tersedia',
                        style: const TextStyle(color: Colors.grey),
                      ),
                      if (data['isOwner'] == true) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Ini toko kamu',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                      if ((data['bio'] ?? '').toString().trim().isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          data['bio'].toString(),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      if ((data['alamat'] ?? '')
                          .toString()
                          .trim()
                          .isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              color: Colors.redAccent,
                              size: 18,
                            ),
                            Flexible(child: Text(data['alamat'].toString())),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Produk tersedia',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (products.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Belum ada produk tersedia.',
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  ...products.map(
                    (product) => Card(
                      color: Colors.white,
                      elevation: 0,
                      child: ListTile(
                        leading: _productThumb(product),
                        title: Text(product['name']?.toString() ?? 'Produk'),
                        subtitle: Text(product['price']?.toString() ?? ''),
                        onTap: () => widget.onOpenProduct(product),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _productThumb(Map<String, dynamic> product) {
    final images = product['images'] as List? ?? const [];
    final path = images.isNotEmpty ? images.first.toString() : '';
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 54,
        height: 54,
        child: path.isEmpty
            ? const ColoredBox(
                color: homeLightBlue,
                child: Icon(Icons.shopping_bag, color: homeBlue),
              )
            : Image(
                image: mavoraImageProvider(path),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: homeLightBlue,
                  child: Icon(Icons.shopping_bag, color: homeBlue),
                ),
              ),
      ),
    );
  }
}
