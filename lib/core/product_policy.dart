class ProductPolicy {
  ProductPolicy._();

  static const int minimumPrice = 1000;

  // Salinan 108 kata dari public.kata_terlarang.
  static const List<String> prohibitedTerms = [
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
  ];

  static bool isPriceAllowed(int price) => price >= minimumPrice;

  static String? prohibitedTermIn(String name, String description) {
    final content = ' $name $description '.toLowerCase();

    for (final term in prohibitedTerms) {
      final paddedTerm = ' ${term.toLowerCase()} ';

      if (content.contains(paddedTerm)) {
        return term;
      }

      // Periksa juga kata yang diikuti atau didahului tanda baca.
      final words = content.split(RegExp(r'[^a-z0-9]+'));
      final termWords = term.toLowerCase().split(' ');

      for (int i = 0; i <= words.length - termWords.length; i++) {
        final candidate = words.skip(i).take(termWords.length).join(' ');

        if (candidate == termWords.join(' ')) {
          return term;
        }
      }
    }

    return null;
  }
}
