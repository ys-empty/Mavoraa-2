import 'package:share_plus/share_plus.dart';

Future<void> shareProduct({
  required String productId,
}) async {
  final link =
      'https://mavora-share.mavora-fikirestu49.workers.dev/?id=$productId';

  await SharePlus.instance.share(
    ShareParams(
      text: 'Lihat produk ini di MAVORA!\n$link',
      title: 'Bagikan Produk MAVORA',
    ),
  );
}