/// The apps MyUang can read notifications from.
///
/// Deliberately short. Every linked app contributes its whole notification
/// stream — chats, promos, shipping updates — so a broad list is what turns
/// capture into noise. These are the ones whose pushes are actually money.
class EWalletCatalog {
  const EWalletCatalog._();

  /// Display name -> the package names that name has shipped under.
  ///
  /// The picker still reads real packages from the device and only offers what
  /// is installed, so an extra entry here costs nothing and keeps the list
  /// working across app rebrands.
  static const Map<String, List<String>> apps = {
    'DANA': ['id.dana'],
    'GoPay': ['com.gojek.gopay'],
    'Shopee': ['com.shopee.id'],
    'ShopeePay': ['com.shopeepay.id'],
    'BCA': ['com.bca.mybca.omni.android', 'com.bca'],
    'blu by BCA Digital': ['com.bcadigital.blu'],
    'Bank Jago': ['com.jago.digitalBanking', 'com.jago.android'],
  };

  /// package name -> display name, flattened once at startup.
  static final Map<String, String> known = {
    for (final entry in apps.entries)
      for (final packageName in entry.value) packageName: entry.key,
  };

  static String? labelFor(String packageName) => known[packageName];

  static List<String> packagesFor(String label) => apps[label] ?? const [];

  static bool supports(String packageName) => known.containsKey(packageName);

  /// Known apps sorted so the wallet picker shows the common ones first.
  static int rank(String packageName) {
    final keys = known.keys.toList();
    final index = keys.indexOf(packageName);
    return index < 0 ? keys.length : index;
  }
}
