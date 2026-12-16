/// Client-side listing guard. Database-side enforcement is also installed in
/// supabase/migrations to prevent bypassing validation from modified clients.
class ProductPolicy {
  ProductPolicy._();

  static const int minimumPrice = 1000;

  static const List<String> prohibitedTerms = [
    'narkoba', 'sabu', 'ganja', 'kokain', 'heroin', 'ekstasi',
    'senjata api', 'pistol', 'amunisi', 'bom', 'bahan peledak',
    'obat keras', 'barang curian',
  ];

  static bool isPriceAllowed(int price) => price >= minimumPrice;

  static String? prohibitedTermIn(String name, String description) {
    final content = '$name $description'.toLowerCase();
    for (final term in prohibitedTerms) {
      if (content.contains(term)) return term;
    }
    return null;
  }
}
