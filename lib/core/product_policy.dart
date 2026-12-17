/// Validasi awal listing di sisi Flutter.
/// 108 istilah pertama mencerminkan public.kata_terlarang (status aktif)
/// pada database Supabase saat audit 17 Desember 2026.
/// 13 istilah tambahan dipertahankan sebagai pembatasan khusus listing Flutter.
class ProductPolicy {
  ProductPolicy._();

  static const int minimumPrice = 1000;

  static const List<String> databaseProhibitedTerms = [
    'diskriminasi',
    'motherfucker',
    'kurang ajar',
    'otak kosong',
    'melecehkan',
    'otak udang',
    'pecundang',
    'pelecehan',
    'bajingan',
    'binatang',
    'brengsek',
    'mati kau',
    'membunuh',
    'asshole',
    'bangsat',
    'bedebah',
    'dibunuh',
    'fucking',
    'habisin',
    'kampang',
    'kampret',
    'keparat',
    'mati lu',
    'ngentod',
    'ngentot',
    'pelacur',
    'pukimak',
    'rasisme',
    'sinting',
    'anjing',
    'anjrit',
    'bangke',
    'bengak',
    'bispak',
    'bungul',
    'celaka',
    'dancuk',
    'dongok',
    'geblek',
    'gigolo',
    'goblog',
    'goblok',
    'habisi',
    'jablay',
    'jancok',
    'jancuk',
    'jembut',
    'k0nt0l',
    'kontol',
    'laknat',
    'mampus',
    'monyet',
    'pantek',
    'sampah',
    'sialan',
    'anjir',
    'bacok',
    'bacot',
    'bitch',
    'bloon',
    'bodat',
    'bodoh',
    'bunuh',
    'dongo',
    'dungu',
    'entot',
    'hajar',
    'iblis',
    'idiot',
    'kimak',
    'leceh',
    'lonte',
    'm3m3k',
    'memek',
    'modar',
    'njing',
    'pecun',
    'peler',
    'pepek',
    'perek',
    'pussy',
    'rasis',
    'setan',
    'tebas',
    'titit',
    'tolol',
    'anjg',
    'babi',
    'bego',
    'cock',
    'coli',
    'cuki',
    'dick',
    'fuck',
    'gila',
    'kera',
    'njir',
    'shit',
    'tahi',
    'taik',
    'asu',
    'asw',
    'cok',
    'cuk',
    'eek',
    'eeq',
    'oon',
    'tai',
  ];

  static const List<String> additionalProductTerms = [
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
  ];

  static final List<String> prohibitedTerms = List.unmodifiable([
    ...databaseProhibitedTerms,
    ...additionalProductTerms,
  ]..sort((a, b) => b.length.compareTo(a.length)));

  static final List<RegExp> _prohibitedPatterns = prohibitedTerms
      .map((term) {
        final escapedTerm = RegExp.escape(term).replaceAll(' ', r'\s+');
        // Raw string dipakai agar karakter batas akhir '$' tidak dianggap
        // sebagai interpolasi string oleh Dart.
        final pattern = r'(^|[^A-Za-z0-9_])' +
            escapedTerm +
            r'($|[^A-Za-z0-9_])';
        return RegExp(pattern, caseSensitive: false);
      })
      .toList(growable: false);

  static bool isPriceAllowed(int price) => price >= minimumPrice;

  static String? prohibitedTermIn(String name, String description) {
    final content = '$name $description';
    for (var index = 0; index < _prohibitedPatterns.length; index++) {
      if (_prohibitedPatterns[index].hasMatch(content)) {
        return prohibitedTerms[index];
      }
    }
    return null;
  }
}