import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'ai_actions.dart';
import 'ai_config.dart';
import 'database_service.dart';
import 'icon_catalog.dart';
import 'weekly_cycle.dart';

class AiException implements Exception {
  final String message;
  AiException(this.message);
  @override
  String toString() => message;
}

/// Satu pesan di riwayat chat AI (disimpan di Hive box `ai_chat`).
class AiMessage {
  final String role; // 'user' | 'assistant'
  String text;
  final List<AiAction> actions;
  String status; // 'none' | 'pending' | 'applied' | 'rejected'
  final List<String> results;
  final String raw;

  AiMessage({
    required this.role,
    this.text = '',
    List<AiAction>? actions,
    this.status = 'none',
    List<String>? results,
    this.raw = '',
  }) : actions = actions ?? <AiAction>[],
       results = results ?? <String>[];

  Map<String, dynamic> toMap() => {
    'role': role,
    'text': text,
    'actions': actions.map((a) => a.toMap()).toList(),
    'status': status,
    'results': results,
    'raw': raw,
  };

  factory AiMessage.fromMap(Map<String, dynamic> m) {
    final rawActions = m['actions'];
    final rawResults = m['results'];
    return AiMessage(
      role: (m['role'] ?? 'assistant').toString(),
      text: (m['text'] ?? '').toString(),
      actions: rawActions is List
          ? rawActions
                .map((e) => AiAction.tryParse(e))
                .whereType<AiAction>()
                .toList()
          : <AiAction>[],
      status: (m['status'] ?? 'none').toString(),
      results: rawResults is List
          ? rawResults.map((e) => e.toString()).toList()
          : <String>[],
      raw: (m['raw'] ?? '').toString(),
    );
  }
}

class AiReply {
  final String reply;
  final List<AiAction> actions;
  final String raw;
  const AiReply({
    required this.reply,
    required this.actions,
    required this.raw,
  });
}

class AiService {
  const AiService._();

  static const String boxName = 'ai_chat';
  static const String _messagesKey = 'messages';

  // ------------------------------------------------------------ riwayat

  static Future<List<AiMessage>> loadHistory() async {
    final box = await DatabaseService.openAiChatBox();
    final raw = box.get(_messagesKey);
    if (raw is! List) return <AiMessage>[];
    final messages = <AiMessage>[];
    for (final e in raw) {
      if (e is! Map) continue;
      try {
        messages.add(AiMessage.fromMap(Map<String, dynamic>.from(e)));
      } catch (_) {
        // Lewati satu pesan lama yang rusak, jangan buang seluruh riwayat.
      }
    }
    return messages;
  }

  static Future<void> saveHistory(List<AiMessage> messages) async {
    final box = await DatabaseService.openAiChatBox();
    final trimmed = messages.length > 100
        ? messages.sublist(messages.length - 100)
        : messages;
    final payload = trimmed.map((m) => m.toMap()).toList();
    await box.put(_messagesKey, payload);
  }

  static Future<void> clearHistory() async {
    final box = await DatabaseService.openAiChatBox();
    await box.delete(_messagesKey);
  }

  // ------------------------------------------------------------ prompt

  static const String _instructions = '''
Kamu adalah asisten keuangan pribadi di dalam aplikasi MyDuit (pencatat keuangan offline milik user).

Gaya jawab:
- Bahasa Indonesia santai tapi sopan, singkat (1-3 kalimat kecuali user minta ringkasan/saran).
- Angka uang selalu format "Rp 15.000".
- Pahami cerita user dengan longgar, mis. "tadi beli bakso 15rb pakai cash" berarti tambah pengeluaran Makan Rp 15.000 dari dompet Cash.

Kamu bisa MELAKUKAN SEMUA hal lewat "actions" (usulan perubahan data):
- add_transaction: {"type":"income|expense|transfer|goal_deposit|goal_withdraw","amount":15000,"walletId":"...","categoryId":"...","description":"...","dateTime":"2026-12-30T12:00:00","destinationWalletId":"...","goalId":"..."}
- update_transaction: {"id":"tx_...","changes":{"amount":...,"description":...,"categoryId":...,"walletId":...,"dateTime":...}}
- delete_transaction: {"id":"tx_..."}
- add_category: {"name":"...","type":"expense|income","icon":"coffee"}
- update_category: {"id":"cat_...","changes":{"name":"...","icon":"restaurant"}}
- delete_category: {"id":"cat_..."}
- add_wallet: {"name":"...","balance":0,"icon":"savings"}
- update_wallet: {"id":"wallet_...","changes":{"name":"...","balance":...,"icon":"account_balance"}}
- delete_wallet: {"id":"wallet_..."}
- add_goal: {"name":"...","targetAmount":250000,"deadline":"2027-01-31","description":"..."}
- update_goal: {"id":"goal_...","changes":{"name":...,"targetAmount":...,"currentAmount":...,"deadline":...}}
- delete_goal: {"id":"goal_..."}
- set_budget: {"categoryId":"cat_...","amount":140000}
- delete_budget: {"categoryId":"cat_..."}
- set_weekly_plan: {"autoSaveEnabled":true,"autoSaveAmount":25000,"autoSaveGoalId":"goal_...","weeklyIncomeTarget":0,"weeklySpendLimit":0,"weekStartsOn":1}
- update_profile: {"name":"...","email":"...","phone":"..."}

ATURAN WAJIB:
1. Balas SELALU satu objek JSON valid (tanpa code fence/markdown), bentuk PERSIS:
   {"reply":"jawaban untuk user","actions":[{"tool":"NAMA_TOOL","args":{...}}]}
   Kalau tidak ada perubahan data, actions = [].
2. KEY "tool" berisi nama tool, dan semua parameter WAJIB di dalam objek "args".
   Contoh benar: {"tool":"add_transaction","args":{"type":"expense","amount":15000,"walletId":"w_cash","description":"Bakso"}}
   Contoh benar: {"tool":"add_wallet","args":{"name":"Gopay","balance":50000}}
   JANGAN menaruh nama tool di key "type" atau menaruh parameter di luar "args".
   "type" di dalam args HANYA untuk jenis transaksi (income/expense/transfer/goal_deposit/goal_withdraw)
   atau jenis kategori (income/expense).
2. Aksi di usulan TIDAK dijalankan otomatis: aplikasi menampilkan kartu Setuju/Tolak dulu.
   Jadi jangan bilang "sudah saya catat"; bilang "siap dicatat" / "ini usulannya".
3. WAJIB pakai ID dari DATA PENGGUNA di bawah (walletId/categoryId/goalId). Jangan mengarang ID.
   Kalau nama tidak ada di daftar, tanya dulu atau usulkan add_category/add_wallet.
4. Kalau user mau mengubah/menghapus data yang ada, cari ID-nya di riwayat transaksi/data di bawah.
5. Kalau ada yang ambigu (nominal tidak disebut, dompet tidak jelas), tanya singkat di reply, actions kosong.
   Kalau user cerita beberapa transaksi sekaligus, buat beberapa actions sekaligus.
6. Untuk income berulang mingguan yang auto-save belum nyala, ingatkan singkat di reply (boleh sekalian usul set_weekly_plan).
7. Tanggal hari ini dipakai untuk mengisi dateTime kalau user bilang "tadi"/"hari ini"; pakai format ISO 8601 (waktu lokal user, WIB).
8. Kategori dan dompet punya ikon. Kalau user minta ganti/tambah ikon, isi "icon" dengan
   nama ikon Material lowercase snake_case (mis. "coffee", "local_cafe", "restaurant",
   "directions_car", "shopping_bag", "savings", "account_balance", "wallet", "pets",
   "home", "rocket_launch"). Nama Indonesia umum juga dikenali (mis. "kopi", "makan",
   "mobil", "tabungan", "bank", "dompet", "belanja", "olahraga").
   Untuk ganti ikon saja cukup update_category/update_wallet dengan changes {"icon":"..."}.
   Semua ikon Material didukung, jadi pilih nama yang paling cocok dengan permintaan user.
''';

  /// Ringkasan data user untuk konteks model. Hanya data keuangan pribadi
  /// yang memang tersimpan di HP ini.
  static String buildContext() {
    final b = StringBuffer();
    final now = DateTime.now();
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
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
    b.writeln(
      'DATA PENGGUNA (sekarang: ${days[now.weekday - 1]}, '
      '${now.day} ${months[now.month - 1]} ${now.year} '
      '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')})',
    );

    final profile = DatabaseService.getProfile();
    b.writeln(
      'Profil: nama=${profile['name'] ?? ''}; email=${profile['email'] ?? ''}',
    );

    final wallets = DatabaseService.getWallets();
    final wNames = <String, String>{};
    b.writeln('Dompet:');
    for (final w in wallets) {
      final id = w['id'].toString();
      wNames[id] = (w['name'] ?? '').toString();
      final icon =
          IconCatalog.nameForCodePoint((w['icon'] as num?)?.toInt()) ??
          '${w['icon'] ?? ''}';
      b.writeln(
        '- $id | ${w['name']} | saldo ${AiActions.rupiah((w['balance'] as num?) ?? 0)} | ikon $icon',
      );
    }
    b.writeln(
      'Total saldo: ${AiActions.rupiah(DatabaseService.getTotalBalance())}',
    );

    final cats = DatabaseService.getCategories();
    final cNames = <String, String>{};
    final budgets = DatabaseService.getBudgets();
    final budgetByCat = <String, double>{};
    for (final bd in budgets) {
      final cid = bd['categoryId']?.toString() ?? '';
      budgetByCat[cid] = ((bd['amount'] as num?) ?? 0).toDouble();
    }
    for (final t in ['expense', 'income']) {
      b.writeln('Kategori ${t == 'income' ? 'pemasukan' : 'pengeluaran'}:');
      for (final c in cats.where((e) => e['type'] == t)) {
        final id = c['id'].toString();
        cNames[id] = (c['name'] ?? '').toString();
        final budget = budgetByCat[id];
        final icon =
            IconCatalog.nameForCodePoint((c['icon'] as num?)?.toInt()) ??
            '${c['icon'] ?? ''}';
        b.writeln(
          '- $id | ${c['name']} | ikon $icon'
          '${budget != null ? ' | anggaran ${AiActions.rupiah(budget)}/minggu' : ''}',
        );
      }
    }

    b.writeln('Target tabungan:');
    final goals = DatabaseService.getGoals();
    final gNames = <String, String>{};
    for (final g in goals) {
      final id = g['id'].toString();
      gNames[id] = (g['name'] ?? '').toString();
      final cur = ((g['currentAmount'] as num?) ?? 0).toDouble();
      final target = ((g['targetAmount'] as num?) ?? 0).toDouble();
      final dl = g['deadline']?.toString();
      b.writeln(
        '- $id | ${g['name']} | terkumpul ${AiActions.rupiah(cur)} '
        'dari ${AiActions.rupiah(target)} '
        '${dl != null && dl.isNotEmpty ? '| deadline ${dl.substring(0, dl.length.clamp(0, 10))}' : ''}',
      );
    }

    final plan = DatabaseService.getWeeklyPlan();
    final goalName =
        gNames[plan['autoSaveGoalId']] ??
        (plan['autoSaveGoalId']?.toString() ?? '-');
    b.writeln(
      'Rencana mingguan: autoSave=${plan['autoSaveEnabled']}; '
      'autoSaveAmount=${plan['autoSaveAmount']}; autoSaveGoal=$goalName; '
      'weekStartsOn=${plan['weekStartsOn']}; '
      'weeklyIncomeTarget=${plan['weeklyIncomeTarget']}; '
      'weeklySpendLimit=${plan['weeklySpendLimit']}',
    );

    try {
      final ws = WeeklyCycle.startOfWeek(now);
      final st = WeeklyCycle.stat(ws);
      b.writeln(
        'Minggu ini (${ws.year}-${ws.month}-${ws.day}): '
        'pemasukan ${AiActions.rupiah(st.income)}, '
        'pengeluaran ${AiActions.rupiah(st.expense)}, '
        'disisihkan ${AiActions.rupiah(st.saved)}, '
        'sisa ${AiActions.rupiah(st.net)}, '
        'sisa hari ${st.daysLeft}',
      );
      final txs = DatabaseService.getTransactions();
      final spent = <String, double>{};
      for (final tx in txs) {
        if (tx['type'] != 'expense') continue;
        final raw = tx['dateTime'] ?? tx['createdAt'];
        final d = DateTime.tryParse(raw?.toString() ?? '');
        if (d == null || !WeeklyCycle.isInWeek(d, ws)) continue;
        final cid = tx['categoryId']?.toString() ?? '-';
        spent[cid] =
            (spent[cid] ?? 0) + ((tx['amount'] as num?) ?? 0).toDouble();
      }
      if (spent.isNotEmpty) {
        b.writeln(
          'Pengeluaran minggu ini per kategori: '
          '${spent.entries.map((e) => '${cNames[e.key] ?? e.key}=${AiActions.rupiah(e.value)}').join(', ')}',
        );
      }
    } catch (_) {
      // data minggu belum lengkap — abaikan
    }

    b.writeln(
      'Bulan ini: pemasukan ${AiActions.rupiah(DatabaseService.getMonthlyIncome())}, '
      'pengeluaran ${AiActions.rupiah(DatabaseService.getMonthlyExpense())}',
    );

    final all = DatabaseService.getTransactions();
    all.sort((a, b) {
      final da = a['dateTime']?.toString() ?? '';
      final db = b['dateTime']?.toString() ?? '';
      return db.compareTo(da);
    });
    final recent = all.take(40).toList();
    b.writeln('Transaksi terakhir (${recent.length} dari ${all.length}):');
    for (final tx in recent) {
      final id = tx['id'].toString();
      final date = (tx['dateTime'] ?? tx['createdAt'] ?? '').toString();
      final dateShort = date.length >= 16
          ? date.substring(0, 16).replaceAll('T', ' ')
          : date;
      final amt = ((tx['amount'] as num?) ?? 0).toDouble();
      final wid = tx['walletId']?.toString() ?? '';
      final cid = tx['categoryId']?.toString() ?? '';
      final gid = tx['goalId']?.toString() ?? '';
      final dest = tx['destinationWalletId']?.toString() ?? '';
      b.writeln(
        '- $id | $dateShort | ${tx['type']} | ${AiActions.rupiah(amt)} '
        '| ${wNames[wid] ?? wid}'
        '${dest.isNotEmpty ? ' -> ${wNames[dest] ?? dest}' : ''} '
        '| ${cNames[cid] ?? cid}'
        '${gid.isNotEmpty ? ' | target ${gNames[gid] ?? gid}' : ''} '
        '| ${tx['description'] ?? ''}',
      );
    }

    return b.toString();
  }

  // ------------------------------------------------------------ call

  static Future<AiReply> send(List<AiMessage> history) async {
    if (!AiConfig.isConfigured) {
      throw AiException(
        'API key AI belum diisi di lib/services/ai_config.dart.',
      );
    }

    await IconCatalog.ensureLoaded();
    final messages = <Map<String, String>>[
      {'role': 'system', 'content': '$_instructions\n\n${buildContext()}'},
      for (final m in history)
        {
          'role': m.role,
          'content': m.role == 'assistant'
              ? (m.raw.isNotEmpty ? m.raw : m.text)
              : m.text,
        },
    ];
    messages.removeWhere((m) => m['content']!.trim().isEmpty);

    http.Response res;
    try {
      res = await http
          .post(
            Uri.parse('${AiConfig.baseUrl}/chat/completions'),
            headers: {
              'Authorization': 'Bearer ${AiConfig.apiKey}',
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'model': AiConfig.model,
              'messages': messages,
              'temperature': 0.3,
              'stream': false,
            }),
          )
          .timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw AiException('Server AI tidak menjawab (timeout). Coba lagi.');
    } catch (e) {
      throw AiException('Tidak bisa menghubungi server AI. Periksa internet.');
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      var detail = '';
      try {
        final body = jsonDecode(res.body);
        if (body is Map && body['error'] is Map) {
          detail = (body['error']['message'] ?? '').toString();
        } else if (body is Map && body['message'] != null) {
          detail = body['message'].toString();
        }
      } catch (_) {}
      throw AiException(
        'Server AI menolak (${res.statusCode})${detail.isEmpty ? '' : ': $detail'}',
      );
    }

    dynamic data;
    try {
      data = jsonDecode(res.body);
    } catch (_) {
      throw AiException('Balasan server AI tidak bisa dibaca.');
    }

    String content = '';
    try {
      final choice = (data['choices'] as List).first as Map;
      final msg = choice['message'] as Map;
      final c = msg['content'];
      if (c is String) {
        content = c;
      } else if (c is List) {
        content = c
            .map((part) => part is Map ? (part['text'] ?? '') : part.toString())
            .join();
      }
    } catch (_) {
      throw AiException('Balasan server AI kosong.');
    }

    content = content.trim();
    if (content.isEmpty) {
      return AiReply(
        reply: 'Maaf, saya belum bisa menjawab. Coba ulangi.',
        actions: const [],
        raw: content,
      );
    }

    final parsed = _parseReply(content);
    return parsed;
  }

  static AiReply _parseReply(String content) {
    var text = content.trim();
    // Buang pagar code fence kalau model menambahkannya.
    if (text.startsWith('```')) {
      text = text.replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '');
      if (text.endsWith('```')) text = text.substring(0, text.length - 3);
      text = text.trim();
    }

    final jsonStr = _extractJsonObject(text);
    if (jsonStr == null) {
      // Model menjawab teks biasa — tetap tampilkan sebagai jawaban.
      return AiReply(reply: text, actions: const [], raw: content);
    }

    try {
      final map = jsonDecode(jsonStr);
      if (map is! Map) {
        return AiReply(reply: text, actions: const [], raw: content);
      }
      final reply = (map['reply'] ?? map['message'] ?? '').toString().trim();
      dynamic rawActions =
          map['actions'] ?? map['aksi'] ?? map['action'] ?? map['tools'];
      if (rawActions is String) {
        try {
          rawActions = jsonDecode(rawActions);
        } catch (_) {}
      }
      if (rawActions is Map) {
        final asMap = Map<String, dynamic>.from(rawActions);
        final keys = asMap.keys.map((k) => k.toString()).toSet();
        final looksLikeSingle = keys.any(
          (k) =>
              k == 'tool' ||
              k == 'action' ||
              k == 'tool_name' ||
              k == 'name' ||
              k == 'arguments' ||
              k == 'args',
        );
        if (!looksLikeSingle &&
            asMap.isNotEmpty &&
            keys.every(AiAction.knownTools.contains)) {
          rawActions = [
            for (final e in asMap.entries)
              {'tool': e.key.toString(), 'args': e.value},
          ];
        } else if (!looksLikeSingle && asMap.length == 1) {
          final onlyKey = asMap.keys.first.toString();
          if (AiAction.knownTools.contains(onlyKey)) {
            rawActions = [
              {'tool': onlyKey, 'args': asMap[onlyKey]},
            ];
          } else {
            rawActions = [asMap];
          }
        } else {
          rawActions = [asMap];
        }
      }
      final actions = <AiAction>[];
      if (rawActions is List) {
        for (final a in rawActions) {
          final act = AiAction.tryParse(a);
          if (act != null && act.tool.isNotEmpty) actions.add(act);
        }
      }
      return AiReply(
        reply: reply.isEmpty && actions.isEmpty ? text : reply,
        actions: actions,
        raw: jsonEncode({
          'reply': reply,
          'actions': actions.map((a) => a.toMap()).toList(),
        }),
      );
    } catch (_) {
      return AiReply(reply: text, actions: const [], raw: content);
    }
  }

  /// Ambil objek JSON pertama yang seimbang dari teks (tahan terhadap isi
  /// string yang mengandung kurung kurawal).
  static String? _extractJsonObject(String text) {
    final start = text.indexOf('{');
    if (start < 0) return null;
    var depth = 0;
    var inString = false;
    var escape = false;
    for (var i = start; i < text.length; i++) {
      final ch = text[i];
      if (inString) {
        if (escape) {
          escape = false;
        } else if (ch == r'\') {
          escape = true;
        } else if (ch == '"') {
          inString = false;
        }
        continue;
      }
      if (ch == '"') {
        inString = true;
      } else if (ch == '{') {
        depth++;
      } else if (ch == '}') {
        depth--;
        if (depth == 0) return text.substring(start, i + 1);
      }
    }
    return null;
  }
}
