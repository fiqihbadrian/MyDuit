import 'dart:convert';

import 'package:flutter/material.dart';

import 'database_service.dart';
import 'icon_catalog.dart';

/// Satu usulan perubahan data dari AI.
///
/// Tidak pernah dijalankan otomatis: user melihat daftar usulan ini lalu
/// menekan **Setuju** atau **Tolak**. Tanpa persetujuan, Hive tidak disentuh.
class AiAction {
  final String tool;
  final Map<String, dynamic> args;

  const AiAction({required this.tool, required this.args});

  static const Set<String> knownTools = {
    'add_transaction',
    'update_transaction',
    'delete_transaction',
    'add_category',
    'update_category',
    'delete_category',
    'add_wallet',
    'update_wallet',
    'delete_wallet',
    'add_goal',
    'update_goal',
    'delete_goal',
    'set_budget',
    'delete_budget',
    'set_weekly_plan',
    'update_profile',
  };

  static dynamic _deepNormalize(dynamic v) {
    if (v is Map) {
      final out = <String, dynamic>{};
      v.forEach((k, val) => out[k.toString()] = _deepNormalize(val));
      return out;
    }
    if (v is List) return v.map(_deepNormalize).toList();
    return v;
  }

  static Map<String, dynamic> _normalizeMap(Map m) {
    final out = <String, dynamic>{};
    m.forEach((k, v) => out[k.toString()] = _deepNormalize(v));
    return out;
  }

  static Map<String, dynamic> _parseArgsValue(dynamic v) {
    if (v is Map) return _normalizeMap(v);
    if (v is String) {
      final text = v.trim();
      if (text.isEmpty) return <String, dynamic>{};
      // Model kadang mengirim args sebagai string JSON.
      try {
        final decoded = jsonDecode(text);
        if (decoded is Map) return _normalizeMap(decoded);
      } catch (_) {}
      // Atau bentuk sederhana "name=Gopay, balance=50000".
      if (text.contains('=') && !text.startsWith('{')) {
        final out = <String, dynamic>{};
        for (final part in text.split(RegExp(r'[,;\n]'))) {
          final i = part.indexOf('=');
          if (i <= 0) continue;
          final k = part.substring(0, i).trim();
          var val = part.substring(i + 1).trim();
          if (k.isEmpty || val.isEmpty) continue;
          if ((val.startsWith('"') && val.endsWith('"')) ||
              (val.startsWith("'") && val.endsWith("'"))) {
            val = val.substring(1, val.length - 1);
          }
          out[k] = val;
        }
        return out;
      }
      // String JSON yang masih dibungkus teks lain.
      final start = text.indexOf('{');
      final end = text.lastIndexOf('}');
      if (start >= 0 && end > start) {
        try {
          final decoded = jsonDecode(text.substring(start, end + 1));
          if (decoded is Map) return _normalizeMap(decoded);
        } catch (_) {}
      }
      return <String, dynamic>{};
    }
    return <String, dynamic>{};
  }

  /// Toleran terhadap berbagai bentuk balasan model:
  /// - `{"tool":"add_wallet","args":{...}}`
  /// - `{"tool":"add_wallet","arguments":"{...}"}` (args berupa string JSON)
  /// - `{"name":"add_wallet","arguments":{...}}`
  /// - `{"type":"add_wallet","name":"Gopay",...}` (bentuk datar)
  /// - `{"add_wallet":{...}}` (map berkunci nama tool)
  static AiAction? tryParse(dynamic input) {
    final raw = _parseArgsValue(input);
    if (raw.isEmpty) return null;
    final action = AiAction._fromNormalizedMap(raw);
    return action.tool.isEmpty ? null : action;
  }

  factory AiAction.fromMap(Map<String, dynamic> m) {
    final action = AiAction._fromNormalizedMap(_normalizeMap(m));
    return AiAction(tool: action.tool, args: action.args);
  }

  factory AiAction._fromNormalizedMap(Map<String, dynamic> rawMap) {
    final raw = Map<String, dynamic>.from(rawMap);

    // Bentuk {"function":{"name":"add_wallet","arguments":{...}}}.
    if (raw['function'] is Map) {
      final fn = _normalizeMap(raw['function'] as Map);
      final fnName = (fn['name'] ?? fn['tool'] ?? '').toString().trim();
      if (knownTools.contains(fnName)) {
        raw['tool'] = fnName;
        raw.remove('function');
        for (final k in ['arguments', 'args', 'parameters', 'params']) {
          if (fn[k] != null && raw[k] == null) raw[k] = fn[k];
        }
      }
    }

    // Bentuk {"add_wallet":{...}} / {"add_wallet":"{...}"}.
    if (raw.length == 1) {
      final onlyKey = raw.keys.first.toString();
      if (knownTools.contains(onlyKey)) {
        return AiAction._fromNormalizedMap({
          'tool': onlyKey,
          'args': raw[onlyKey],
        });
      }
    }

    String tool = '';
    String? toolFromKey;
    for (final k in [
      'tool',
      'action',
      'tool_name',
      'function',
      'command',
      'toolName',
      'method',
    ]) {
      final v = (raw[k] ?? '').toString().trim();
      if (knownTools.contains(v)) {
        tool = v;
        toolFromKey = k;
        break;
      }
    }
    if (tool.isEmpty) {
      for (final k in ['type', 'name', 'method']) {
        final v = (raw[k] ?? '').toString().trim();
        if (knownTools.contains(v)) {
          tool = v;
          toolFromKey = k;
          break;
        }
      }
    }
    if (tool.isEmpty && raw['args'] is Map) {
      final a = _normalizeMap(raw['args'] as Map);
      if (a.length == 1) {
        final k = a.keys.first.toString();
        if (knownTools.contains(k)) {
          return AiAction(tool: k, args: _parseArgsValue(a[k]));
        }
      }
    }

    final argKeys = [
      'args',
      'arguments',
      'parameters',
      'params',
      'input',
      'payload',
      'data',
    ];
    Map<String, dynamic> args = <String, dynamic>{};
    for (final k in argKeys) {
      if (raw.containsKey(k)) {
        final parsed = _parseArgsValue(raw[k]);
        if (parsed.isNotEmpty) {
          args = parsed;
          break;
        }
      }
    }

    final toolKeys = {
      'tool',
      'action',
      'tool_name',
      'toolName',
      'function',
      'command',
      'method',
      ...argKeys,
    };
    for (final e in raw.entries) {
      if (toolKeys.contains(e.key)) continue;
      if (toolFromKey != null && e.key == toolFromKey) continue;
      args.putIfAbsent(e.key, () => _deepNormalize(e.value));
    }
    // Kalau raw['name'] bukan nama tool, ia bagian argumen.
    final rawName = (raw['name'] ?? '').toString().trim();
    if (rawName.isNotEmpty && !knownTools.contains(rawName)) {
      args.putIfAbsent('name', () => rawName);
    }
    // Kalau args sendiri menyimpan tool.
    if (tool.isEmpty) {
      final nestedTool = (args['tool'] ?? args['action'] ?? '')
          .toString()
          .trim();
      if (knownTools.contains(nestedTool)) {
        tool = nestedTool;
        args.remove('tool');
        args.remove('action');
      }
    }
    return AiAction(tool: tool, args: args);
  }

  static String? knownToolName(dynamic input) => tryParse(input)?.tool;

  Map<String, dynamic> toMap() => {'tool': tool, 'args': args};
}

/// Menjelaskan & menjalankan [AiAction] lewat [DatabaseService].
class AiActions {
  const AiActions._();

  // ------------------------------------------------------------ formatting

  static String rupiah(num n) =>
      'Rp ${n.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}';

  static String _typeLabel(String type) {
    switch (type) {
      case 'income':
        return 'pemasukan';
      case 'expense':
        return 'pengeluaran';
      case 'transfer':
        return 'transfer';
      case 'goal_deposit':
        return 'setor target';
      case 'goal_withdraw':
        return 'tarik target';
      default:
        return type;
    }
  }

  static String _normalizeType(Map<String, dynamic> a) {
    String raw = '';
    for (final k in [
      'transactionType',
      'txType',
      'transaction_type',
      'kind',
      'jenis',
      'jenisTransaksi',
      'type',
    ]) {
      final v = (a[k] ?? '').toString().trim();
      if (v.isNotEmpty && v != 'add_transaction') {
        raw = v;
        break;
      }
    }
    final t = raw.toLowerCase();
    if (t == 'income' ||
        t == 'pemasukan' ||
        t == 'masuk' ||
        t == 'uang masuk') {
      return 'income';
    }
    if (t == 'expense' ||
        t == 'pengeluaran' ||
        t == 'keluar' ||
        t == 'uang keluar') {
      return 'expense';
    }
    if (t == 'transfer' || t == 'pindah' || t == 'pindahkan') return 'transfer';
    if (t == 'goal_deposit' ||
        t == 'deposit' ||
        t == 'setor' ||
        t == 'menabung' ||
        t == 'tabung') {
      return 'goal_deposit';
    }
    if (t == 'goal_withdraw' ||
        t == 'withdraw' ||
        t == 'tarik' ||
        t == 'ambil') {
      return 'goal_withdraw';
    }
    return t.isEmpty ? 'expense' : t;
  }

  static String _normalizeCatType(Map<String, dynamic> a) {
    String raw = '';
    for (final k in [
      'categoryType',
      'catType',
      'kind',
      'jenis',
      'tipe',
      'type',
    ]) {
      final v = (a[k] ?? '').toString().trim();
      if (v.isNotEmpty && v != 'add_category' && v != 'update_category') {
        raw = v;
        break;
      }
    }
    final t = raw.toLowerCase();
    return (t == 'income' || t == 'pemasukan' || t == 'masuk')
        ? 'income'
        : 'expense';
  }

  static String _str(Map<String, dynamic> a, List<String> keys) {
    for (final k in keys) {
      final v = a[k];
      if (v != null && v.toString().trim().isNotEmpty)
        return v.toString().trim();
    }
    return '';
  }

  static double? _numArg(Map<String, dynamic> a, List<String> keys) {
    for (final k in keys) {
      final v = a[k];
      if (v is num) return v.toDouble();
      if (v is String) {
        final cleaned = v
            .replaceAll(RegExp(r'[^0-9.,-]'), '')
            .replaceAll('.', '')
            .replaceAll(',', '.');
        final p = double.tryParse(cleaned);
        if (p != null) return p;
      }
    }
    return null;
  }

  static int? _intArg(Map<String, dynamic> a, List<String> keys) {
    for (final k in keys) {
      final v = a[k];
      if (v is int) return v;
      if (v is num) return v.toInt();
      if (v is String) {
        final p = int.tryParse(v.trim());
        if (p != null) return p;
        final d = double.tryParse(v.trim());
        if (d != null) return d.toInt();
      }
    }
    return null;
  }

  static DateTime? _dateArg(Map<String, dynamic> a, List<String> keys) {
    final s = _str(a, keys);
    if (s.isEmpty) return null;
    return DateTime.tryParse(s);
  }

  static Object? _iconRaw(Map<String, dynamic> a) {
    for (final k in [
      'icon',
      'iconName',
      'icon_name',
      'ikon',
      'simbol',
      'symbol',
      'iconCodePoint',
      'icon_code_point',
      'iconCode',
      'icon_code',
      'kode_ikon',
    ]) {
      final v = a[k];
      if (v is num) return v;
      if (v is Map) {
        final inner = v['name'] ?? v['value'] ?? v['icon'];
        if (inner != null && inner.toString().trim().isNotEmpty) return inner;
      }
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    return null;
  }

  static String? _iconLabel(Map<String, dynamic> a) {
    final raw = _iconRaw(a);
    if (raw == null) return null;
    final cp = IconCatalog.lookup(raw);
    return IconCatalog.nameForCodePoint(cp) ?? raw.toString();
  }

  static Future<int?> _resolveIconArg(Map<String, dynamic> a) async {
    final raw = _iconRaw(a);
    if (raw == null) return null;
    await IconCatalog.ensureLoaded();
    return IconCatalog.lookup(raw);
  }

  // ------------------------------------------------------------ lookup

  static Map<String, dynamic>? _resolveWallet(String key) {
    if (key.isEmpty) return null;
    final wallets = DatabaseService.getWallets();
    for (final w in wallets) {
      if (w['id'] == key) return w;
    }
    final k = key.toLowerCase();
    for (final w in wallets) {
      if ((w['name'] ?? '').toString().toLowerCase() == k) return w;
    }
    for (final w in wallets) {
      if ((w['name'] ?? '').toString().toLowerCase().contains(k)) return w;
    }
    return null;
  }

  static Map<String, dynamic>? _resolveCategory(String key, {String? type}) {
    if (key.isEmpty) return null;
    final cats = DatabaseService.getCategories();
    for (final c in cats) {
      if (c['id'] == key) return c;
    }
    final k = key.toLowerCase();
    Iterable<Map<String, dynamic>> pool = type == null
        ? cats
        : cats.where((c) => c['type'] == type);
    for (final c in pool) {
      if ((c['name'] ?? '').toString().toLowerCase() == k) return c;
    }
    for (final c in pool) {
      if ((c['name'] ?? '').toString().toLowerCase().contains(k)) return c;
    }
    if (type != null) {
      // Kalau tipe tidak cocok, cari kategori paling mirip apa pun tipenya.
      for (final c in cats) {
        if ((c['name'] ?? '').toString().toLowerCase() == k) return c;
      }
    }
    return null;
  }

  static Map<String, dynamic>? _resolveGoal(String key) {
    if (key.isEmpty) return null;
    final goals = DatabaseService.getGoals();
    for (final g in goals) {
      if (g['id'] == key) return g;
    }
    final k = key.toLowerCase();
    for (final g in goals) {
      if ((g['name'] ?? '').toString().toLowerCase() == k) return g;
    }
    for (final g in goals) {
      if ((g['name'] ?? '').toString().toLowerCase().contains(k)) return g;
    }
    return null;
  }

  static Map<String, dynamic>? _resolveTx(String id) {
    if (id.isEmpty) return null;
    for (final tx in DatabaseService.getTransactions()) {
      if (tx['id'] == id) return tx;
    }
    return null;
  }

  // ------------------------------------------------------------ describe

  /// Kalimat pendek yang dibaca user di kartu persetujuan.
  static String describe(AiAction action) {
    final a = action.args;
    switch (action.tool) {
      case 'add_transaction':
        final type = _normalizeType(a);
        final amount = _numArg(a, ['amount', 'nominal', 'jumlah']) ?? 0;
        final wallet = _resolveWallet(
          _str(a, ['walletId', 'wallet', 'dompet']),
        );
        final dest = _resolveWallet(
          _str(a, ['destinationWalletId', 'destinationWallet', 'toWallet']),
        );
        final cat = _resolveCategory(
          _str(a, ['categoryId', 'category', 'kategori']),
          type: type == 'income' ? 'income' : 'expense',
        );
        final goal = _resolveGoal(_str(a, ['goalId', 'goal', 'target']));
        final desc = _str(a, ['description', 'desc', 'catatan', 'note']);
        final at =
            _dateArg(a, ['dateTime', 'date', 'tanggal']) ?? DateTime.now();
        final parts = <String>[
          'Catat ${_typeLabel(type)} ${rupiah(amount)}',
          if (desc.isNotEmpty) '· "$desc"',
          if (wallet != null) 'di ${wallet['name']}',
          if (dest != null) '→ ${dest['name']}',
          if (cat != null) '· ${cat['name']}',
          if (goal != null) '· target ${goal['name']}',
          '· ${_shortDate(at)}',
        ];
        return parts.join(' ');

      case 'update_transaction':
        final id = _str(a, ['id', 'transactionId']);
        final tx = _resolveTx(id);
        final label = tx == null
            ? id
            : '${tx['description'] ?? ''} (${rupiah((tx['amount'] as num?) ?? 0)})';
        return 'Ubah transaksi $label';

      case 'delete_transaction':
        final tx = _resolveTx(_str(a, ['id', 'transactionId']));
        return tx == null
            ? 'Hapus transaksi ${_str(a, ['id', 'transactionId'])}'
            : 'Hapus transaksi "${tx['description'] ?? ''}" ${rupiah((tx['amount'] as num?) ?? 0)}';

      case 'add_category':
        final icon = _iconLabel(a);
        return 'Tambah kategori ${_str(a, ['name', 'nama'])} '
            '(${_normalizeCatType(a) == 'income' ? 'pemasukan' : 'pengeluaran'})'
            '${icon != null ? ' · ikon $icon' : ''}';

      case 'update_category':
        final c = _resolveCategory(_str(a, ['id', 'categoryId']));
        final changes = a['changes'] is Map
            ? Map<String, dynamic>.from(a['changes'] as Map)
            : a;
        final name = _str(changes, ['name', 'nama']);
        final icon = _iconLabel(changes);
        final typeChanged = changes.containsKey('type');
        final detail = <String>[
          if (name.isNotEmpty) 'nama: $name',
          if (icon != null) 'ikon: $icon',
          if (typeChanged)
            'tipe: ${_normalizeCatType(changes) == 'income' ? 'pemasukan' : 'pengeluaran'}',
        ];
        final label = c?['name'] ?? _str(a, ['name', 'nama']);
        return 'Ubah kategori ${label.isEmpty ? _str(a, ['id', 'categoryId']) : label}'
            '${detail.isEmpty ? '' : ' · ${detail.join(', ')}'}';

      case 'delete_category':
        final c = _resolveCategory(_str(a, ['id', 'categoryId']));
        return 'Hapus kategori ${c?['name'] ?? _str(a, ['id', 'categoryId'])}';

      case 'add_wallet':
        final bal = _numArg(a, ['balance', 'initialBalance', 'saldo']) ?? 0;
        final icon = _iconLabel(a);
        return 'Tambah dompet ${_str(a, ['name', 'nama'])}'
            '${bal > 0 ? ' · saldo awal ${rupiah(bal)}' : ''}'
            '${icon != null ? ' · ikon $icon' : ''}';

      case 'update_wallet':
        final w = _resolveWallet(_str(a, ['id', 'walletId']));
        final changes = a['changes'] is Map
            ? Map<String, dynamic>.from(a['changes'] as Map)
            : a;
        final name = _str(changes, ['name', 'nama']);
        final icon = _iconLabel(changes);
        final bal = _numArg(changes, ['balance', 'saldo']);
        final detail = <String>[
          if (name.isNotEmpty) 'nama: $name',
          if (icon != null) 'ikon: $icon',
          if (bal != null) 'saldo: ${rupiah(bal)}',
        ];
        return 'Ubah dompet ${w?['name'] ?? _str(a, ['id', 'walletId'])}'
            '${detail.isEmpty ? '' : ' · ${detail.join(', ')}'}';

      case 'delete_wallet':
        final w = _resolveWallet(_str(a, ['id', 'walletId']));
        return 'Hapus dompet ${w?['name'] ?? _str(a, ['id', 'walletId'])}';

      case 'add_goal':
        final target = _numArg(a, ['targetAmount', 'target', 'amount']) ?? 0;
        return 'Tambah target ${_str(a, ['name', 'nama'])} · ${rupiah(target)}';

      case 'update_goal':
        final g = _resolveGoal(_str(a, ['id', 'goalId']));
        return 'Ubah target ${g?['name'] ?? _str(a, ['id', 'goalId'])}';

      case 'delete_goal':
        final g = _resolveGoal(_str(a, ['id', 'goalId']));
        return 'Hapus target ${g?['name'] ?? _str(a, ['id', 'goalId'])}';

      case 'set_budget':
        final c = _resolveCategory(
          _str(a, ['categoryId', 'category', 'kategori']),
          type: 'expense',
        );
        final amount = _numArg(a, ['amount', 'limit', 'nominal']) ?? 0;
        return 'Anggaran ${c?['name'] ?? _str(a, ['categoryId', 'category', 'kategori'])} '
            '${rupiah(amount)}/minggu';

      case 'delete_budget':
        final c = _resolveCategory(
          _str(a, ['categoryId', 'category', 'kategori']),
          type: 'expense',
        );
        return 'Hapus anggaran ${c?['name'] ?? _str(a, ['categoryId', 'category', 'kategori'])}';

      case 'set_weekly_plan':
        final plan = DatabaseService.getWeeklyPlan();
        final parts = <String>[];
        if (a.containsKey('autoSaveEnabled')) {
          parts.add(
            a['autoSaveEnabled'] == true
                ? 'auto-sisih AKTIF'
                : 'auto-sisih MATI',
          );
        }
        final amt = _numArg(a, ['autoSaveAmount']);
        if (amt != null) parts.add('sisihkan ${rupiah(amt)}/minggu');
        final goalKey = _str(a, ['autoSaveGoalId', 'autoSaveGoal']);
        if (goalKey.isNotEmpty) {
          final g = _resolveGoal(goalKey);
          parts.add('ke target ${g?['name'] ?? goalKey}');
        }
        final incomeTarget = _numArg(a, ['weeklyIncomeTarget']);
        if (incomeTarget != null)
          parts.add('target pemasukan ${rupiah(incomeTarget)}');
        final spendLimit = _numArg(a, ['weeklySpendLimit']);
        if (spendLimit != null)
          parts.add('batas belanja ${rupiah(spendLimit)}');
        if (a.containsKey('weekStartsOn')) {
          parts.add(
            'minggu mulai hari ${_dayName(_intArg(a, ['weekStartsOn']) ?? (plan['weekStartsOn'] as int?) ?? 1)}',
          );
        }
        return 'Atur rencana mingguan: ${parts.isEmpty ? '(tidak ada perubahan)' : parts.join(', ')}';

      case 'update_profile':
        final parts = <String>[];
        for (final k in ['name', 'email', 'phone']) {
          if (a.containsKey(k)) parts.add('$k = ${a[k]}');
        }
        return 'Ubah profil: ${parts.join(', ')}';

      default:
        return 'Aksi tidak dikenal: ${action.tool}';
    }
  }

  static String _shortDate(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  static String _dayName(int weekday) {
    const names = [
      '',
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    return (weekday >= 1 && weekday <= 7) ? names[weekday] : 'Senin';
  }

  // ------------------------------------------------------------ apply

  /// Jalankan aksi yang sudah disetujui user. Mengembalikan catatan singkat.
  static Future<String> apply(AiAction action) async {
    final a = action.args;
    switch (action.tool) {
      case 'add_transaction':
        return _applyAddTransaction(a);
      case 'update_transaction':
        return _applyUpdateTransaction(a);
      case 'delete_transaction':
        return _applyDeleteTransaction(a);
      case 'add_category':
        return _applyAddCategory(a);
      case 'update_category':
        return _applyUpdateCategory(a);
      case 'delete_category':
        final c = _resolveCategory(_str(a, ['id', 'categoryId']));
        if (c == null) return 'Kategori tidak ditemukan.';
        await DatabaseService.deleteCategory(c['id'] as String);
        return 'Kategori ${c['name']} dihapus.';
      case 'add_wallet':
        return _applyAddWallet(a);
      case 'update_wallet':
        return _applyUpdateWallet(a);
      case 'delete_wallet':
        final w = _resolveWallet(_str(a, ['id', 'walletId']));
        if (w == null) return 'Dompet tidak ditemukan.';
        await DatabaseService.deleteWallet(w['id'] as String);
        return 'Dompet ${w['name']} dihapus.';
      case 'add_goal':
        return _applyAddGoal(a);
      case 'update_goal':
        return _applyUpdateGoal(a);
      case 'delete_goal':
        final g = _resolveGoal(_str(a, ['id', 'goalId']));
        if (g == null) return 'Target tidak ditemukan.';
        await DatabaseService.deleteGoal(g['id'] as String);
        return 'Target ${g['name']} dihapus.';
      case 'set_budget':
        return _applySetBudget(a);
      case 'delete_budget':
        final c = _resolveCategory(
          _str(a, ['categoryId', 'category', 'kategori']),
          type: 'expense',
        );
        if (c == null) return 'Kategori tidak ditemukan.';
        await DatabaseService.deleteBudget(c['id'] as String);
        return 'Anggaran ${c['name']} dihapus.';
      case 'set_weekly_plan':
        return _applyWeeklyPlan(a);
      case 'update_profile':
        final profile = DatabaseService.getProfile();
        for (final k in ['name', 'email', 'phone']) {
          if (a.containsKey(k) && a[k] != null) profile[k] = a[k].toString();
        }
        await DatabaseService.updateProfile(profile);
        return 'Profil diperbarui.';
      default:
        throw Exception('Aksi tidak dikenal: ${action.tool}');
    }
  }

  static Future<String> _applyAddTransaction(Map<String, dynamic> a) async {
    final type = _normalizeType(a);
    final amount = _numArg(a, ['amount', 'nominal', 'jumlah']) ?? 0;
    if (amount <= 0) throw Exception('Nominal harus lebih dari 0.');

    final w = _resolveWallet(_str(a, ['walletId', 'wallet', 'dompet']));
    if (w == null) {
      final wallets = DatabaseService.getWallets();
      if (wallets.isEmpty) throw Exception('Belum ada dompet.');
      throw Exception(
        'Dompet "${_str(a, ['walletId', 'wallet', 'dompet'])}" tidak ditemukan. '
        'Pilihan: ${wallets.map((e) => '${e['name']} (${e['id']})').join(', ')}',
      );
    }

    String? destId;
    if (type == 'transfer') {
      final d = _resolveWallet(
        _str(a, ['destinationWalletId', 'destinationWallet', 'toWallet']),
      );
      if (d == null) throw Exception('Dompet tujuan tidak ditemukan.');
      if (d['id'] == w['id'])
        throw Exception('Dompet tujuan sama dengan sumber.');
      destId = d['id'] as String;
    }

    Map<String, dynamic>? cat;
    final catKey = _str(a, ['categoryId', 'category', 'kategori']);
    if (catKey.isNotEmpty) {
      cat = _resolveCategory(
        catKey,
        type: (type == 'income') ? 'income' : 'expense',
      );
    }

    String? goalId;
    if (type == 'goal_deposit' || type == 'goal_withdraw') {
      final g = _resolveGoal(_str(a, ['goalId', 'goal', 'target']));
      if (g == null) {
        final goals = DatabaseService.getGoals();
        throw Exception(
          'Target tabungan tidak ditemukan. '
          'Pilihan: ${goals.map((e) => '${e['name']} (${e['id']})').join(', ')}',
        );
      }
      goalId = g['id'] as String;
    }

    final at = _dateArg(a, ['dateTime', 'date', 'tanggal']) ?? DateTime.now();
    final desc = _str(a, ['description', 'desc', 'catatan', 'note']);

    await DatabaseService.addTransaction({
      'type': type,
      'walletId': w['id'],
      'destinationWalletId': destId,
      'categoryId': cat?['id'],
      'goalId': goalId,
      'amount': amount,
      'description': desc.isEmpty ? _typeLabel(type) : desc,
      'attachmentPath': null,
      'dateTime': at.toIso8601String(),
      'isRecurring': false,
      'recurringPeriod': null,
    });

    return 'Tercatat: ${_typeLabel(type)} ${rupiah(amount)}'
        '${desc.isEmpty ? '' : ' ($desc)'}'
        ' di ${w['name']}'
        '${cat == null ? '' : ' · ${cat['name']}'}.';
  }

  static Future<String> _applyUpdateTransaction(Map<String, dynamic> a) async {
    final tx = _resolveTx(_str(a, ['id', 'transactionId']));
    if (tx == null) return 'Transaksi tidak ditemukan.';
    final changes =
        a['changes'] is Map
              ? Map<String, dynamic>.from(a['changes'] as Map)
              : Map<String, dynamic>.from(a)
          ..remove('id');
    final merged = Map<String, dynamic>.from(tx);

    if (changes.containsKey('type')) {
      merged['type'] = _normalizeType(changes);
    }
    final amt = _numArg(changes, ['amount', 'nominal']);
    if (amt != null) merged['amount'] = amt;
    if (changes.containsKey('description')) {
      merged['description'] = changes['description']?.toString() ?? '';
    }
    final dateRaw = _str(changes, ['dateTime', 'date', 'tanggal']);
    if (dateRaw.isNotEmpty) {
      final d = DateTime.tryParse(dateRaw);
      if (d != null) merged['dateTime'] = d.toIso8601String();
    }
    final wk = _str(changes, ['walletId', 'wallet', 'dompet']);
    if (wk.isNotEmpty) {
      final w = _resolveWallet(wk);
      if (w == null) throw Exception('Dompet "$wk" tidak ditemukan.');
      merged['walletId'] = w['id'];
    }
    final ck = _str(changes, ['categoryId', 'category', 'kategori']);
    if (ck.isNotEmpty) {
      final c = _resolveCategory(
        ck,
        type: merged['type'] == 'income' ? 'income' : 'expense',
      );
      if (c == null) throw Exception('Kategori "$ck" tidak ditemukan.');
      merged['categoryId'] = c['id'];
    }
    final gk = _str(changes, ['goalId', 'goal', 'target']);
    if (gk.isNotEmpty) {
      final g = _resolveGoal(gk);
      if (g == null) throw Exception('Target "$gk" tidak ditemukan.');
      merged['goalId'] = g['id'];
    }
    final dk = _str(changes, ['destinationWalletId', 'destinationWallet']);
    if (dk.isNotEmpty) {
      final d = _resolveWallet(dk);
      if (d == null) throw Exception('Dompet tujuan "$dk" tidak ditemukan.');
      merged['destinationWalletId'] = d['id'];
    }

    await DatabaseService.updateTransaction(tx['id'] as String, merged);
    return 'Transaksi diperbarui.';
  }

  static Future<String> _applyDeleteTransaction(Map<String, dynamic> a) async {
    final tx = _resolveTx(_str(a, ['id', 'transactionId']));
    if (tx == null) return 'Transaksi tidak ditemukan.';
    await DatabaseService.deleteTransaction(tx['id'] as String);
    return 'Transaksi "${tx['description'] ?? ''}" dihapus.';
  }

  static Future<String> _applyAddCategory(Map<String, dynamic> a) async {
    final name = _str(a, ['name', 'nama']);
    if (name.isEmpty) throw Exception('Nama kategori kosong.');
    final type = _normalizeCatType(a);
    final existing = DatabaseService.getCategories().where(
      (c) => (c['name'] ?? '').toString().toLowerCase() == name.toLowerCase(),
    );
    for (final c in existing) {
      if (c['type'] == type) return 'Kategori $name sudah ada.';
    }
    final icon = await _resolveIconArg(a) ?? Icons.category.codePoint;
    final id = await DatabaseService.addCategory(name, icon, 0xFFAFCBEE, type);
    return 'Kategori $name ditambahkan ($id).';
  }

  static Future<String> _applyUpdateCategory(Map<String, dynamic> a) async {
    final c = _resolveCategory(_str(a, ['id', 'categoryId']));
    if (c == null) return 'Kategori tidak ditemukan.';
    final upd = <String, dynamic>{};
    final changes =
        a['changes'] is Map
              ? Map<String, dynamic>.from(a['changes'] as Map)
              : Map<String, dynamic>.from(a)
          ..remove('id');
    final name = _str(changes, ['name', 'nama']);
    if (name.isNotEmpty) upd['name'] = name;
    if (changes.containsKey('type')) {
      upd['type'] = _normalizeCatType(changes);
    }
    if (changes.containsKey('color')) upd['color'] = changes['color'];
    final iconRaw = _iconRaw(changes);
    if (iconRaw != null) {
      final icon = await _resolveIconArg(changes);
      if (icon == null) {
        return 'Ikon "$iconRaw" tidak dikenali. Pakai nama icon Material, mis. coffee, restaurant, savings.';
      }
      upd['icon'] = icon;
    }
    if (upd.isEmpty) return 'Tidak ada perubahan.';
    await DatabaseService.updateCategory(c['id'] as String, upd);
    return 'Kategori ${c['name']} diperbarui.';
  }

  static Future<String> _applyAddWallet(Map<String, dynamic> a) async {
    final name = _str(a, ['name', 'nama']);
    if (name.isEmpty) throw Exception('Nama dompet kosong.');
    final bal = _numArg(a, ['balance', 'initialBalance', 'saldo']) ?? 0;
    final icon =
        await _resolveIconArg(a) ?? Icons.account_balance_wallet.codePoint;
    final id = await DatabaseService.addWallet(name, icon, 0xFFAFCBEE, bal);
    return 'Dompet $name ditambahkan dengan saldo ${rupiah(bal)} ($id).';
  }

  static Future<String> _applyUpdateWallet(Map<String, dynamic> a) async {
    final w = _resolveWallet(_str(a, ['id', 'walletId']));
    if (w == null) return 'Dompet tidak ditemukan.';
    final changes =
        a['changes'] is Map
              ? Map<String, dynamic>.from(a['changes'] as Map)
              : Map<String, dynamic>.from(a)
          ..remove('id');
    final upd = <String, dynamic>{};
    final name = _str(changes, ['name', 'nama']);
    if (name.isNotEmpty) upd['name'] = name;
    final bal = _numArg(changes, ['balance', 'saldo']);
    if (bal != null) upd['balance'] = bal;
    final iconRaw = _iconRaw(changes);
    if (iconRaw != null) {
      final icon = await _resolveIconArg(changes);
      if (icon == null) {
        return 'Ikon "$iconRaw" tidak dikenali. Pakai nama icon Material, mis. wallet, savings, account_balance.';
      }
      upd['icon'] = icon;
    }
    if (upd.isEmpty) return 'Tidak ada perubahan.';
    await DatabaseService.updateWallet(w['id'] as String, upd);
    return 'Dompet ${w['name']} diperbarui.';
  }

  static Future<String> _applyAddGoal(Map<String, dynamic> a) async {
    final name = _str(a, ['name', 'nama']);
    if (name.isEmpty) throw Exception('Nama target kosong.');
    final target = _numArg(a, ['targetAmount', 'target', 'amount']) ?? 0;
    if (target <= 0) throw Exception('Target dana harus lebih dari 0.');
    final deadline = _dateArg(a, ['deadline', 'tanggal']);
    final desc = _str(a, ['description', 'desc', 'catatan']);
    final id = await DatabaseService.addGoal(
      name,
      Icons.flag.codePoint,
      0xFFAFCBEE,
      target,
      deadline,
      desc.isEmpty ? null : desc,
    );
    return 'Target $name ditambahkan (${rupiah(target)} · $id).';
  }

  static Future<String> _applyUpdateGoal(Map<String, dynamic> a) async {
    final g = _resolveGoal(_str(a, ['id', 'goalId']));
    if (g == null) return 'Target tidak ditemukan.';
    final changes =
        a['changes'] is Map
              ? Map<String, dynamic>.from(a['changes'] as Map)
              : Map<String, dynamic>.from(a)
          ..remove('id');
    final upd = <String, dynamic>{};
    final name = _str(changes, ['name', 'nama']);
    if (name.isNotEmpty) upd['name'] = name;
    final target = _numArg(changes, ['targetAmount', 'target']);
    if (target != null) upd['targetAmount'] = target;
    final cur = _numArg(changes, ['currentAmount', 'terkumpul']);
    if (cur != null) upd['currentAmount'] = cur;
    final deadline = _str(changes, ['deadline']);
    if (deadline.isNotEmpty) {
      final d = DateTime.tryParse(deadline);
      upd['deadline'] = d?.toIso8601String();
    }
    if (changes.containsKey('description')) {
      upd['description'] = changes['description']?.toString();
    }
    if (upd.isEmpty) return 'Tidak ada perubahan.';
    await DatabaseService.updateGoal(g['id'] as String, upd);
    return 'Target ${g['name']} diperbarui.';
  }

  static Future<String> _applySetBudget(Map<String, dynamic> a) async {
    final key = _str(a, ['categoryId', 'category', 'kategori']);
    final c = _resolveCategory(key, type: 'expense');
    if (c == null) {
      final cats = DatabaseService.getCategories(type: 'expense');
      throw Exception(
        'Kategori "$key" tidak ditemukan. '
        'Pilihan: ${cats.map((e) => '${e['name']} (${e['id']})').join(', ')}',
      );
    }
    final amount = _numArg(a, ['amount', 'limit', 'nominal']) ?? 0;
    if (amount < 0) throw Exception('Anggaran tidak boleh negatif.');
    await DatabaseService.setBudget(c['id'] as String, amount);
    return 'Anggaran ${c['name']} diset ${rupiah(amount)}/minggu.';
  }

  static Future<String> _applyWeeklyPlan(Map<String, dynamic> a) async {
    final plan = DatabaseService.getWeeklyPlan();
    if (a.containsKey('autoSaveEnabled')) {
      plan['autoSaveEnabled'] = a['autoSaveEnabled'] == true;
    }
    final amt = _numArg(a, ['autoSaveAmount']);
    if (amt != null) plan['autoSaveAmount'] = amt;
    final goalKey = _str(a, ['autoSaveGoalId', 'autoSaveGoal']);
    if (goalKey.isNotEmpty) {
      final g = _resolveGoal(goalKey);
      if (g == null) throw Exception('Target "$goalKey" tidak ditemukan.');
      plan['autoSaveGoalId'] = g['id'];
    }
    if (amt != null && amt > 0 && !a.containsKey('autoSaveEnabled')) {
      plan['autoSaveEnabled'] = true;
    }
    final incomeTarget = _numArg(a, ['weeklyIncomeTarget']);
    if (incomeTarget != null) plan['weeklyIncomeTarget'] = incomeTarget;
    final spendLimit = _numArg(a, ['weeklySpendLimit']);
    if (spendLimit != null) plan['weeklySpendLimit'] = spendLimit;
    if (a.containsKey('weekStartsOn')) {
      final d = _intArg(a, ['weekStartsOn']);
      if (d != null && d >= 1 && d <= 7) plan['weekStartsOn'] = d;
    }
    await DatabaseService.saveWeeklyPlan(plan);
    return 'Rencana mingguan disimpan.';
  }
}
