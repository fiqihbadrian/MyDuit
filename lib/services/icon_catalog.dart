import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Katalog semua ikon Material (basisnya, tanpa varian sharp/rounded/outlined)
/// yang dimuat dari `assets/material_icons.json`.
///
/// Dipakai oleh picker ikon kategori/dompet dan oleh aksi AI supaya AI bisa
/// memilih nama ikon Material apa pun, bukan cuma daftar kecil bawaan.
class IconCatalog {
  const IconCatalog._();

  static const String assetPath = 'assets/material_icons.json';

  static Map<String, int> _byName = <String, int>{};
  static Map<int, String> _byCode = <int, String>{};
  static List<String> _names = <String>[];
  static bool _loaded = false;
  static Future<void>? _loading;

  /// Alias nama Indonesia/umum ke nama ikon Material.
  static const Map<String, String> aliases = {
    // Makanan & minuman
    'makan': 'restaurant',
    'makanan': 'restaurant',
    'food': 'restaurant',
    'masak': 'restaurant',
    'kopi': 'local_cafe',
    'cafe': 'local_cafe',
    'coffee': 'local_cafe',
    'minuman': 'local_bar',
    'jajan': 'fastfood',
    'snack': 'fastfood',
    'mie': 'ramen_dining',
    'bakso': 'ramen_dining',
    // Transportasi
    'mobil': 'directions_car',
    'motor': 'motorcycle',
    'ojek': 'motorcycle',
    'transport': 'directions_car',
    'transportasi': 'directions_car',
    'bensin': 'local_gas_station',
    'parkir': 'local_parking',
    'tol': 'toll',
    'bus': 'directions_bus',
    'kereta': 'train',
    'pesawat': 'flight',
    'kapal': 'directions_boat',
    'sepeda': 'directions_bike',
    'roket': 'rocket',
    // Rumah & utilitas
    'rumah': 'home',
    'kos': 'home_work',
    'sewa': 'home_work',
    'listrik': 'electric_bolt',
    'token_listrik': 'electric_bolt',
    'air': 'water_drop',
    'internet': 'wifi',
    'pulsa': 'phone_android',
    'hp': 'phone_android',
    'tv': 'tv',
    // Belanja & penampilan
    'belanja': 'shopping_bag',
    'shopping': 'shopping_bag',
    'pasar': 'storefront',
    'toko': 'store',
    'mall': 'local_mall',
    'baju': 'checkroom',
    'pakaian': 'checkroom',
    'kosmetik': 'face',
    'kecantikan': 'spa',
    'salon': 'content_cut',
    'barber': 'content_cut',
    // Hiburan & olahraga
    'hiburan': 'movie',
    'film': 'movie',
    'nonton': 'movie',
    'musik': 'music_note',
    'game': 'sports_esports',
    'main': 'sports_esports',
    'olahraga': 'fitness_center',
    'gym': 'fitness_center',
    'sepakbola': 'sports_soccer',
    'basket': 'sports_basketball',
    'renang': 'pool',
    // Kesehatan
    'kesehatan': 'medical_services',
    'sehat': 'health_and_safety',
    'obat': 'medication',
    'dokter': 'local_hospital',
    'rumah_sakit': 'local_hospital',
    'asuransi': 'health_and_safety',
    'darurat': 'emergency',
    // Pendidikan
    'pendidikan': 'school',
    'sekolah': 'school',
    'kuliah': 'school',
    'buku': 'menu_book',
    'kursus': 'school',
    'les': 'school',
    // Pekerjaan & pemasukan
    'gaji': 'work',
    'kerja': 'work',
    'pekerjaan': 'work',
    'bonus': 'paid',
    'thr': 'paid',
    'freelance': 'laptop',
    'usaha': 'storefront',
    'bisnis': 'business',
    'investasi': 'trending_up',
    'saham': 'trending_up',
    'reksa_dana': 'trending_up',
    'bunga': 'paid',
    'dividen': 'paid',
    // Tabungan
    'tabungan': 'savings',
    'nabung': 'savings',
    'dana_darurat': 'savings',
    'target': 'flag',
    'goal': 'flag',
    // Dompet & pembayaran
    'bank': 'account_balance',
    'dompet': 'account_balance_wallet',
    'wallet': 'account_balance_wallet',
    'cash': 'payments',
    'tunai': 'payments',
    'uang': 'attach_money',
    'money': 'attach_money',
    'gopay': 'account_balance_wallet',
    'ovo': 'account_balance_wallet',
    'dana': 'account_balance_wallet',
    'shopeepay': 'account_balance_wallet',
    'qris': 'qr_code',
    'kartu': 'credit_card',
    'kredit': 'credit_card',
    'debit': 'credit_card',
    'paylater': 'credit_card',
    'transfer': 'currency_exchange',
    // Tagihan & langganan
    'tagihan': 'receipt_long',
    'pajak': 'receipt_long',
    'cicilan': 'receipt_long',
    'langganan': 'subscriptions',
    'netflix': 'subscriptions',
    'spotify': 'subscriptions',
    'utang': 'money_off',
    'piutang': 'payments',
    // Hadiah & sosial
    'hadiah': 'card_giftcard',
    'kado': 'redeem',
    'donasi': 'volunteer_activism',
    'sedekah': 'volunteer_activism',
    'zakat': 'volunteer_activism',
    'charity': 'volunteer_activism',
    // Liburan
    'liburan': 'flight',
    'travel': 'luggage',
    'jalan_jalan': 'luggage',
    'hotel': 'hotel',
    'pantai': 'beach_access',
    'wisata': 'tour',
    // Anak & hewan
    'anak': 'child_care',
    'bayi': 'child_friendly',
    'mainan': 'toys',
    'peliharaan': 'pets',
    'hewan': 'pets',
    'kucing': 'pets',
    'anjing': 'pets',
    'burung': 'pets',
    // Lain-lain
    'service': 'build',
    'perbaikan': 'build',
    'bengkel': 'car_repair',
    'rumah_tangga': 'home',
    'kebersihan': 'cleaning_services',
    'laundry': 'local_laundry_service',
    'foto': 'camera',
    'kantor': 'business',
    'gudang': 'warehouse',
    'pabrik': 'factory',
    'pertanian': 'agriculture',
    'proyek': 'engineering',
    'dokumen': 'description',
    'lain': 'category',
    'lainnya': 'category',
    'umum': 'category',
    'kategori': 'category',
  };

  static Future<void> ensureLoaded() {
    if (_loaded) return Future.value();
    return _loading ??= _load();
  }

  static Future<void> _load() async {
    try {
      final raw = await rootBundle.loadString(assetPath);
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        final map = <String, int>{};
        decoded.forEach((k, v) {
          if (v is int) map[k.toString()] = v;
          if (v is num) map[k.toString()] = v.toInt();
        });
        _byName = map;
        _byCode = {for (final e in map.entries) e.value: e.key};
        _names = map.keys.toList()..sort();
      }
    } catch (_) {
      // Katalog gagal dimuat: picker masih punya daftar ikon populer.
    } finally {
      _loaded = true;
    }
  }

  static bool get isLoaded => _loaded;
  static int get count => _names.length;
  static List<String> get names => _names;

  static String normalizeName(Object? raw) {
    var s = (raw ?? '').toString().trim().toLowerCase();
    if (s.startsWith('icons.')) s = s.substring(6);
    if (s.startsWith('icon.')) s = s.substring(5);
    if (s.startsWith('material_')) s = s.substring(9);
    s = s.replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    s = s.replaceAll(RegExp(r'^_+|_+$'), '');
    return s;
  }

  static int? codePointForName(String name) => _byName[name];
  static String? nameForCodePoint(int? codePoint) => _byCode[codePoint];

  /// Cari codePoint ikon dari nama/alias/numerik. Harus dipanggil setelah
  /// [ensureLoaded] jika ingin hasil lengkap.
  static int? lookup(Object? raw) {
    if (raw == null) return null;
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    final text = raw.toString().trim();
    if (text.isEmpty) return null;
    if (text.startsWith('0x') || text.startsWith('0X')) {
      final n = int.tryParse(text.substring(2), radix: 16);
      if (n != null) return n;
    }
    final maybeInt = int.tryParse(text);
    if (maybeInt != null && maybeInt > 1000) return maybeInt;

    final norm = normalizeName(text);
    if (norm.isEmpty) return null;
    final alias = aliases[norm];
    final key = alias ?? norm;
    final exact = _byName[key];
    if (exact != null) return exact;
    if (key.length < 3) return null;

    // Fuzzy: cocok sebagian (mis. "rocket" -> "rocket_launch").
    String? best;
    for (final n in _names) {
      if (n.contains(key)) {
        if (best == null || n.length < best.length) best = n;
      }
    }
    if (best != null) return _byName[best];
    // Coba alias yang mengandung kata kunci.
    for (final e in aliases.entries) {
      if (e.key.contains(norm) || norm.contains(e.key)) {
        final cp = _byName[e.value];
        if (cp != null) return cp;
      }
    }
    return null;
  }

  static Future<int?> resolve(Object? raw, {int? fallback}) async {
    await ensureLoaded();
    return lookup(raw) ?? fallback;
  }

  /// Cari nama ikon untuk query (nama Material atau alias Indonesia).
  static List<String> search(String query) {
    final norm = normalizeName(query);
    if (norm.isEmpty) return _names;
    final out = <String>{};
    for (final n in _names) {
      if (n.contains(norm)) out.add(n);
    }
    for (final e in aliases.entries) {
      if (e.key.contains(norm) ||
          e.value.contains(norm) ||
          nContainsAlias(norm, e.key)) {
        out.add(e.value);
      }
    }
    final list = out.toList()..sort();
    return list;
  }

  static bool nContainsAlias(String norm, String aliasKey) {
    final a = aliasKey.split('_');
    final q = norm.split('_');
    return a.any((part) => part.length >= 3 && q.contains(part));
  }
}
