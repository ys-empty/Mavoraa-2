import 'package:flutter_test/flutter_test.dart';
import 'package:mavora/core/product_policy.dart';

void main() {
  group('ProductPolicy', () {
    test('accepts the minimum price of Rp1.000', () {
      expect(ProductPolicy.isPriceAllowed(1000), isTrue);
    });

    test('rejects a price below Rp1.000', () {
      expect(ProductPolicy.isPriceAllowed(999), isFalse);
    });

    test('rejects prohibited terms in product title or description', () {
      expect(ProductPolicy.prohibitedTermIn('Produk baru', 'menjual senjata api'), 'senjata api');
    });

    test('accepts a normal product listing', () {
      expect(ProductPolicy.prohibitedTermIn('Buku kuliah', 'Kondisi masih bagus'), isNull);
    });
  });
}
