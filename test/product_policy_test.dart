import 'package:flutter_test/flutter_test.dart';
import 'package:mavora/core/product_policy.dart';

const expectedSupabaseTerms = <String>{
  'anjg',
  'anjing',
  'anjir',
  'anjrit',
  'asshole',
  'asu',
  'asw',
  'babi',
  'bacok',
  'bacot',
  'bajingan',
  'bangke',
  'bangsat',
  'bedebah',
  'bego',
  'bengak',
  'binatang',
  'bispak',
  'bitch',
  'bloon',
  'bodat',
  'bodoh',
  'brengsek',
  'bungul',
  'bunuh',
  'celaka',
  'cock',
  'cok',
  'coli',
  'cuk',
  'cuki',
  'dancuk',
  'dibunuh',
  'dick',
  'diskriminasi',
  'dongo',
  'dongok',
  'dungu',
  'eek',
  'eeq',
  'entot',
  'fuck',
  'fucking',
  'geblek',
  'gigolo',
  'gila',
  'goblog',
  'goblok',
  'habisi',
  'habisin',
  'hajar',
  'iblis',
  'idiot',
  'jablay',
  'jancok',
  'jancuk',
  'jembut',
  'k0nt0l',
  'kampang',
  'kampret',
  'keparat',
  'kera',
  'kimak',
  'kontol',
  'kurang ajar',
  'laknat',
  'leceh',
  'lonte',
  'm3m3k',
  'mampus',
  'mati kau',
  'mati lu',
  'melecehkan',
  'membunuh',
  'memek',
  'modar',
  'monyet',
  'motherfucker',
  'ngentod',
  'ngentot',
  'njing',
  'njir',
  'oon',
  'otak kosong',
  'otak udang',
  'pantek',
  'pecun',
  'pecundang',
  'pelacur',
  'pelecehan',
  'peler',
  'pepek',
  'perek',
  'pukimak',
  'pussy',
  'rasis',
  'rasisme',
  'sampah',
  'setan',
  'shit',
  'sialan',
  'sinting',
  'tahi',
  'tai',
  'taik',
  'tebas',
  'titit',
  'tolol',
};

const expectedAdditionalTerms = <String>{
  'narkoba',
  'sabu',
  'ganja',
  'kokain',
  'heroin',
  'ekstasi',
  'senjata api',
  'pistol',
  'amunisi',
  'bom',
  'bahan peledak',
  'obat keras',
  'barang curian',
};

void main() {
  group('ProductPolicy', () {
    test('accepts the minimum price of Rp1.000', () {
      expect(ProductPolicy.isPriceAllowed(1000), isTrue);
    });

    test('rejects a price below Rp1.000', () {
      expect(ProductPolicy.isPriceAllowed(999), isFalse);
    });

    test('matches the exact active dictionary from Supabase', () {
      expect(
        ProductPolicy.databaseProhibitedTerms.toSet(),
        expectedSupabaseTerms,
      );
      expect(ProductPolicy.databaseProhibitedTerms, hasLength(108));
    });

    test('rejects every active Supabase term as a standalone word', () {
      for (final term in expectedSupabaseTerms) {
        expect(
          ProductPolicy.prohibitedTermIn('Produk', term),
          term,
          reason: 'Istilah "$term" harus ditolak.',
        );
      }
    });

    test('preserves and rejects every additional Flutter restriction', () {
      expect(
        ProductPolicy.additionalProductTerms.toSet(),
        expectedAdditionalTerms,
      );
      for (final term in expectedAdditionalTerms) {
        expect(
          ProductPolicy.prohibitedTermIn('Produk', term),
          term,
          reason: 'Pembatasan tambahan "$term" harus tetap ditolak.',
        );
      }
    });

    test('rejects a database term in product title or description', () {
      expect(
        ProductPolicy.prohibitedTermIn('Produk baru', 'kurang ajar'),
        'kurang ajar',
      );
    });

    test(
      'matches database terms without case sensitivity and with flexible spaces',
      () {
        expect(
          ProductPolicy.prohibitedTermIn('Produk', 'KURANG    AJAR'),
          'kurang ajar',
        );
      },
    );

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
