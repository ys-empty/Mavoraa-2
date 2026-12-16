import 'dart:async';

import 'package:flutter/material.dart';

import 'services/mavora_data_service.dart';
import 'core/mavora_image.dart';

const Color chatBlue = Color(0xFF0875E8);
const Color chatLightBlue = Color(0xFFDCEEFF);
const Color chatBackground = Color(0xFFF7FAFE);

// HALAMAN DAFTAR CHAT
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController searchController = TextEditingController();
  final MavoraDataService dataService = MavoraDataService();
  List<Map<String, dynamic>> _conversations = [];
  StreamSubscription<List<Map<String, dynamic>>>? _conversationSubscription;
  bool _loading = true;
  bool _refreshInProgress = false;
  bool _refreshPending = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadConversations();
    _conversationSubscription = dataService.streamConversationChanges().listen(
      (_) => _loadConversations(),
      onError: (Object error) {
        // Daftar chat tetap bisa digunakan melalui pemuatan awal/manual refresh
        // walaupun koneksi Realtime sedang terputus.
        debugPrint('MAVORA conversation realtime error: $error');
      },
    );
  }

  Future<void> _loadConversations() async {
    if (_refreshInProgress) {
      _refreshPending = true;
      return;
    }

    _refreshInProgress = true;
    try {
      final rows = await dataService.loadConversations();
      if (!mounted) return;
      setState(() {
        _conversations = rows;
        _loading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error.toString();
      });
    } finally {
      _refreshInProgress = false;
      if (mounted && _refreshPending) {
        _refreshPending = false;
        _loadConversations();
      }
    }
  }

  @override
  void dispose() {
    _conversationSubscription?.cancel();
    searchController.dispose();
    super.dispose();
  }

  Future<void> bukaPercakapan(Map<String, dynamic> chat) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChatConversationPage(chat: chat)),
    );

    if (mounted) _loadConversations();
  }

  @override
  Widget build(BuildContext context) {
    final keyword = searchController.text.toLowerCase();

    final filteredChats = _conversations.where((chat) {
      return chat['name'].toString().toLowerCase().contains(keyword) ||
          chat['product'].toString().toLowerCase().contains(keyword) ||
          chat['message'].toString().toLowerCase().contains(keyword);
    }).toList();

    return Scaffold(
      backgroundColor: chatBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Pesan',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(18, 5, 18, 18),
            child: TextField(
              controller: searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari nama, produk, atau isi pesan...',
                hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
                prefixIcon: const Icon(Icons.search, color: chatBlue),
                filled: true,
                fillColor: chatLightBlue.withValues(alpha: 0.5),
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _loadError != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Gagal memuat pesan: $_loadError',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _loadConversations,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
                  )
                : filteredChats.isEmpty
                ? _buildEmptyState(keyword.isNotEmpty)
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredChats.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 20, color: Colors.grey.shade200),
                    itemBuilder: (context, index) {
                      return _buildChatItem(filteredChats[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isSearching) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 115,
              height: 115,
              decoration: BoxDecoration(
                color: chatLightBlue.withValues(alpha: 0.65),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.chat_bubble_outline_rounded,
                color: chatBlue,
                size: 57,
              ),
            ),
            const SizedBox(height: 25),
            Text(
              isSearching ? 'PESAN TIDAK DITEMUKAN' : 'BELUM ADA PESAN',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              isSearching
                  ? 'Coba gunakan kata kunci pencarian lainnya.'
                  : 'Mulai obrolan dengan penjual untuk bertanya tentang produk yang kamu minati.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.grey,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatChatTime(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) return value?.toString() ?? '';
    final now = DateTime.now();
    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
  }

  Widget _buildChatItem(Map<String, dynamic> chat) {
    final unread = chat['unread'] == true;
    final foto = (chat['sellerPhoto'] ?? '').toString();
    final preview = (chat['message'] ?? 'Mulai percakapan').toString();

    return InkWell(
      onTap: () => bukaPercakapan(chat),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            CircleAvatar(
              radius: 27,
              backgroundColor: chatLightBlue,
              backgroundImage: foto.isNotEmpty
                  ? mavoraImageProvider(foto)
                  : null,
              child: foto.isEmpty
                  ? const Icon(Icons.store, color: chatBlue, size: 29)
                  : null,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    chat['name'].toString(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    chat['product'].toString(),
                    style: const TextStyle(color: chatBlue, fontSize: 11),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    preview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: unread ? Colors.black87 : Colors.grey,
                      fontWeight: unread ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _formatChatTime(chat['time']),
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

// Navigasi Chat
class ChatConversationPage extends StatefulWidget {
  final Map<String, dynamic> chat;

  const ChatConversationPage({super.key, required this.chat});

  @override
  State<ChatConversationPage> createState() => _ChatConversationPageState();
}

class _ChatConversationPageState extends State<ChatConversationPage> {
  final TextEditingController messageController = TextEditingController();
  final ScrollController scrollController = ScrollController();
  final TextEditingController chatSearchController = TextEditingController();
  final List<GlobalKey> messageKeys = [];
  final MavoraDataService dataService = MavoraDataService();
  final List<Map<String, dynamic>> _messages = [];
  StreamSubscription<List<Map<String, dynamic>>>? _messageSubscription;
  bool isSearching = false;
  List<int> searchMatches = [];
  int activeMatchIndex = 0;

  @override
  void initState() {
    super.initState();
    final conversationId = widget.chat['id'].toString();
    _messageSubscription = dataService
        .streamMessages(conversationId)
        .listen(
          (rows) {
            final mapped = rows.map((row) {
              final timestamp = DateTime.tryParse(
                row['dibuat_pada']?.toString() ?? '',
              )?.toLocal();
              final time = timestamp == null
                  ? ''
                  : '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
              return <String, dynamic>{
                'id': row['id_pesan'],
                'text': row['isi_pesan'] ?? '',
                'isMe':
                    row['id_pengirim']?.toString() == dataService.currentUserId,
                'time': time,
                'dibacaPada': row['dibaca_pada'],
                'deletedAt': row['dihapus_pada'],
                'isDeleted': row['dihapus_pada'] != null,
                'pengirim': row['id_pengirim'],
              };
            }).toList();
            if (!mounted) return;
            setState(() {
              _messages
                ..clear()
                ..addAll(mapped);
              if (mapped.isNotEmpty) {
                widget.chat['message'] = mapped.last['text'];
                if (messageController.text ==
                    'Apakah produk ini masih tersedia?') {
                  messageController.clear();
                }
              } else if (messageController.text.isEmpty) {
                messageController.text = 'Apakah produk ini masih tersedia?';
              }
            });
            if (rows.any(
              (row) =>
                  row['id_pengirim']?.toString() != dataService.currentUserId &&
                  row['dibaca_pada'] == null,
            )) {
              dataService
                  .markConversationRead(conversationId)
                  .catchError((_) {});
            }
          },
          onError: (Object error) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Gagal memuat pesan: $error')),
              );
            }
          },
        );
  }

  List<Map<String, dynamic>> get messages => _messages;

  @override
  void dispose() {
    _messageSubscription?.cancel();
    messageController.dispose();
    chatSearchController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  void bukaPencarian() {
    setState(() {
      isSearching = true;
      chatSearchController.clear();
      searchMatches = [];
      activeMatchIndex = 0;
    });
  }

  void tutupPencarian() {
    setState(() {
      isSearching = false;
      chatSearchController.clear();
      searchMatches = [];
      activeMatchIndex = 0;
    });
  }

  void cariPesan(String keyword) {
    final q = keyword.trim().toLowerCase();
    setState(() {
      searchMatches = q.isEmpty
          ? []
          : List<int>.generate(messages.length, (i) => i)
                .where(
                  (i) =>
                      messages[i]['isDeleted'] != true &&
                      messages[i]['text'].toString().toLowerCase().contains(q),
                )
                .toList();
      activeMatchIndex = 0;
    });
    if (searchMatches.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && searchMatches.isNotEmpty) {
          _lompatKeHasil(searchMatches.first);
        }
      });
    }
  }

  void _lompatKeHasil(int messageIndex) {
    if (messageIndex < 0 || messageIndex >= messageKeys.length) return;
    final keyContext = messageKeys[messageIndex].currentContext;
    if (keyContext == null) return;
    Scrollable.ensureVisible(
      keyContext,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      alignment: 0.35,
    );
  }

  void hasilSebelumnya() {
    if (searchMatches.isEmpty) return;
    setState(() {
      activeMatchIndex =
          (activeMatchIndex - 1 + searchMatches.length) % searchMatches.length;
    });
    _lompatKeHasil(searchMatches[activeMatchIndex]);
  }

  void hasilBerikutnya() {
    if (searchMatches.isEmpty) return;
    setState(() {
      activeMatchIndex = (activeMatchIndex + 1) % searchMatches.length;
    });
    _lompatKeHasil(searchMatches[activeMatchIndex]);
  }

  Future<void> kirimPesan() async {
    final isi = messageController.text.trim();
    if (isi.isEmpty) return;
    messageController.clear();
    try {
      await dataService.sendMessage(widget.chat['id'].toString(), isi);
    } catch (error) {
      if (!mounted) return;
      messageController.text = isi;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Pesan gagal dikirim: $error')));
    }
  }

  Future<void> _konfirmasiHapusPesan(Map<String, dynamic> message) async {
    final messageId = message['id']?.toString() ?? '';
    if (messageId.isEmpty || message['isDeleted'] == true) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus pesan?'),
        content: const Text(
          'Pesan akan diganti dengan penanda bahwa pesan telah dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await dataService.deleteMessage(messageId);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Pesan gagal dihapus: $error')));
    }
  }

  Widget _buildWelcomePanel() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: chatBlue.withValues(alpha: 0.12)),
            ),
            child: const Icon(
              Icons.chat_bubble_outline_rounded,
              size: 55,
              color: chatBlue,
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Mulai Percakapan',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 9),
          const Text(
            'Kirim pesan pertama untuk memulai\npercakapan dengan penjual.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFCF7),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE7DCCB)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1E9DF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.info_outline,
                        color: Color(0xFF76513E),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Batasan Chat MAVORA',
                        style: TextStyle(
                          color: Color(0xFF76513E),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Mohon maaf, saat ini chat MAVORA hanya mendukung komunikasi berbasis teks. Pengiriman foto, video, pesan suara, telepon, dan fitur panggilan belum tersedia.',
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                _buildSafetyTip(
                  Icons.storefront_outlined,
                  'Pastikan informasi, harga, dan kondisi barang sudah sesuai dengan Detail Produk.',
                ),
                const SizedBox(height: 8),
                _buildSafetyTip(
                  Icons.chat_bubble_outline,
                  'Untuk mengirim foto, video, atau melakukan panggilan, lanjutkan melalui WhatsApp.',
                ),
                const SizedBox(height: 8),
                _buildSafetyTip(
                  Icons.shield_outlined,
                  'Periksa kembali nomor tujuan. Jangan pernah memberikan OTP, PIN, password, atau kode keamanan.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSafetyTip(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: const Color(0xFF76513E)),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 10.5,
              height: 1.4,
              color: Colors.black87,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProductCard() {
    final imagePath = (widget.chat['productImage'] ?? '').toString();
    final hasImage = imagePath.isNotEmpty;
    final productName = (widget.chat['product'] ?? 'Produk').toString();
    final productPrice = (widget.chat['productPrice'] ?? '').toString();
    final productCondition = (widget.chat['productCondition'] ?? '').toString();
    final productRegion = (widget.chat['productRegion'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: SizedBox(
              width: 58,
              height: 58,
              child: hasImage
                  ? Image(
                      image: mavoraImageProvider(imagePath),
                      fit: BoxFit.cover,
                    )
                  : Container(
                      color: chatLightBlue,
                      child: const Icon(
                        Icons.shopping_bag_outlined,
                        color: chatBlue,
                        size: 28,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TANYA PRODUK',
                  style: TextStyle(
                    color: chatBlue,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (productPrice.isNotEmpty)
                  Text(
                    productPrice,
                    style: const TextStyle(
                      color: Color(0xFFC94E24),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                if (productCondition.isNotEmpty || productRegion.isNotEmpty)
                  Text(
                    [
                      productCondition,
                      productRegion,
                    ].where((value) => value.isNotEmpty).join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.grey, fontSize: 9),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final foto = widget.chat['sellerPhoto'].toString();

    return Scaffold(
      backgroundColor: chatBackground,
      appBar: AppBar(
        backgroundColor: chatBlue,
        foregroundColor: Colors.white,
        surfaceTintColor: chatBlue,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: isSearching
            ? TextField(
                controller: chatSearchController,
                autofocus: true,
                onChanged: cariPesan,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                cursorColor: Colors.white,
                decoration: InputDecoration(
                  hintText: 'Cari di percakapan...',
                  hintStyle: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                ),
              )
            : Row(
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor: Colors.white,
                    backgroundImage: foto.isNotEmpty
                        ? mavoraImageProvider(foto)
                        : null,
                    child: foto.isEmpty
                        ? const Icon(Icons.store, color: chatBlue, size: 21)
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.chat['name'].toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          widget.chat['product'].toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
        actions: [
          if (isSearching) ...[
            if (chatSearchController.text.isNotEmpty)
              IconButton(
                tooltip: 'Hapus pencarian',
                icon: const Icon(Icons.close),
                onPressed: () {
                  chatSearchController.clear();
                  cariPesan('');
                },
              ),
            IconButton(
              tooltip: 'Tutup pencarian',
              icon: const Icon(Icons.check),
              onPressed: tutupPencarian,
            ),
          ] else
            IconButton(
              tooltip: 'Cari di percakapan',
              icon: const Icon(Icons.search, color: Colors.white),
              onPressed: bukaPencarian,
            ),
        ],
      ),
      body: Column(
        children: [
          if (isSearching && chatSearchController.text.trim().isNotEmpty)
            Container(
              width: double.infinity,
              color: chatLightBlue,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      searchMatches.isEmpty
                          ? 'Pesan tidak ditemukan'
                          : '${activeMatchIndex + 1} dari ${searchMatches.length} hasil',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Hasil sebelumnya',
                    onPressed: searchMatches.isEmpty ? null : hasilSebelumnya,
                    icon: const Icon(Icons.keyboard_arrow_up),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Hasil berikutnya',
                    onPressed: searchMatches.isEmpty ? null : hasilBerikutnya,
                    icon: const Icon(Icons.keyboard_arrow_down),
                  ),
                ],
              ),
            ),
          Expanded(
            child: messages.isEmpty
                ? _buildWelcomePanel()
                : ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.all(15),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      while (messageKeys.length < messages.length) {
                        messageKeys.add(GlobalKey());
                      }
                      final message = messages[index];
                      final isMe = message['isMe'] == true;
                      final isDeleted = message['isDeleted'] == true;
                      final isMatch = searchMatches.contains(index);
                      final isActiveMatch =
                          searchMatches.isNotEmpty &&
                          searchMatches[activeMatchIndex] == index;

                      return Container(
                        key: messageKeys[index],
                        child: Align(
                          alignment: isMe
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: GestureDetector(
                            onLongPress: isMe && !isDeleted
                                ? () => _konfirmasiHapusPesan(message)
                                : null,
                            child: Container(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width * 0.75,
                              ),
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 15,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                color: isActiveMatch
                                    ? const Color(0xFFFFE59A)
                                    : (isMatch
                                          ? const Color(0xFFFFF3CD)
                                          : (isDeleted
                                                ? Colors.grey.shade200
                                                : (isMe
                                                      ? chatBlue
                                                      : Colors.white))),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    message['text'].toString(),
                                    style: TextStyle(
                                      color: isDeleted
                                          ? Colors.black54
                                          : ((isMatch)
                                                ? Colors.black87
                                                : (isMe
                                                      ? Colors.white
                                                      : Colors.black87)),
                                      fontSize: 14,
                                      fontStyle: isDeleted
                                          ? FontStyle.italic
                                          : FontStyle.normal,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    message['time'].toString(),
                                    style: TextStyle(
                                      color: isMe
                                          ? Colors.white70
                                          : Colors.grey,
                                      fontSize: 9,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (messages.isEmpty) _buildProductCard(),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            color: Colors.white,
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: messageController,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Tulis pesan...',
                        filled: true,
                        fillColor: chatBackground,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => kirimPesan(),
                    ),
                  ),
                  const SizedBox(width: 9),
                  CircleAvatar(
                    radius: 23,
                    backgroundColor: chatBlue,
                    child: IconButton(
                      onPressed: kirimPesan,
                      icon: const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 20,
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
}
