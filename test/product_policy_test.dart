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

    test('contains the 108 active terms from the Supabase dictionary', () {
      expect(ProductPolicy.databaseProhibitedTerms, hasLength(108));
    });

    test('rejects a database term in product title or description', () {
      expect(
        ProductPolicy.prohibitedTermIn('Produk baru', 'kurang ajar'),
        'kurang ajar',
      );
    });

    test('matches database terms without case sensitivity and with flexible spaces', () {
      expect(
        ProductPolicy.prohibitedTermIn('Produk', 'KURANG    AJAR'),
        'kurang ajar',
      );
    });

    test('keeps the existing additional product restrictions', () {
      expect(
        ProductPolicy.prohibitedTermIn('Produk', 'senjata api'),
        'senjata api',
      );
    });

    test('does not reject a prohibited sequence inside a normal word', () {
      expect(
        ProductPolicy.prohibitedTermIn('Detail produk', 'Kondisi sangat baik'),
        isNull,
      );
    });

    test('accepts a normal product listing', () {
      expect(
        ProductPolicy.prohibitedTermIn('Buku kuliah', 'Kondisi masih bagus'),
        isNull,
      );
    });
  });
}