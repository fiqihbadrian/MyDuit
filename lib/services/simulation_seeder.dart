import 'package:hive/hive.dart';

import 'database_service.dart';

/// Isi data simulasi supaya layar "Minggu Ini" langsung ada artinya.
///
/// Cerita yang direkonstruksi: pemasukan Rp 150.000 ke rekening dan Rp 150.000
/// ke cash tiap minggu (Rp 300.000/minggu, Rp 1.200.000/bulan), habis untuk
/// makan/jajan/transport, tidak pernah ada yang disisihkan. Modul ini menulis
/// 8 minggu ke belakang dengan pola itu, plus satu target "Casing HP" yang
/// disisihkan otomatis tiap minggu.
///
/// Semua data lama dihapus lebih dulu — ini untuk mencoba alur, bukan untuk
/// dipakai bersama data sungguhan.
class SimulationSeeder {
  const SimulationSeeder._();

  /// Hapus transaksi/target/anggaran lama, lalu isi 8 minggu simulasi.
  static Future<void> seed({int weeks = 8}) async {
    await Hive.box(DatabaseService.transactionsBox).clear();
    await Hive.box(DatabaseService.goalsBox).clear();
    await Hive.box(DatabaseService.budgetsBox).clear();
    await Hive.box(DatabaseService.walletsBox).clear();

    final now = DateTime.now();
    final thisWeek = _startOfWeek(now);

    // ---------------------------------------------------------------
    // Wallet — dua sumber pemasukan seperti yang diceritakan.
    // ---------------------------------------------------------------
    await Hive.box(DatabaseService.walletsBox).putAll({
      'wallet_bank': {
        'id': 'wallet_bank',
        'name': 'Rekening',
        'icon': 0xe1a6, // account_balance
        'color': 0xFFAFCBEE,
        'balance': 0.0,
        'displayOrder': 0,
        'linkedApps': <String>[],
        'createdAt': now.toIso8601String(),
      },
      'wallet_cash': {
        'id': 'wallet_cash',
        'name': 'Cash',
        'icon': 0xe2bd, // money
        'color': 0xFFFFC46B,
        'balance': 0.0,
        'displayOrder': 1,
        'linkedApps': <String>[],
        'createdAt': now.toIso8601String(),
      },
      'wallet_tabungan': {
        'id': 'wallet_tabungan',
        'name': 'Tabungan',
        'icon': 0xf0a2, // savings
        'color': 0xFF6BD59A,
        'balance': 0.0,
        'displayOrder': 2,
        'linkedApps': <String>[],
        'createdAt': now.toIso8601String(),
      },
    });

    // ---------------------------------------------------------------
    // Kategori — pengeluaran yang benar-benar menghabiskan tiap minggu.
    // ---------------------------------------------------------------
    final cats = <Map<String, dynamic>>[
      {'id': 'cat_makan', 'name': 'Makan', 'icon': 0xe56c, 'color': 0xFFF59E0B, 'type': 'expense'},
      {'id': 'cat_jajan', 'name': 'Jajan', 'icon': 0xe3ad, 'color': 0xFFE2668E, 'type': 'expense'},
      {'id': 'cat_transport', 'name': 'Transport', 'icon': 0xe1d5, 'color': 0xFF6BA8E2, 'type': 'expense'},
      {'id': 'cat_pulsa', 'name': 'Pulsa & Data', 'icon': 0xe1ba, 'color': 0xFF9B8CE2, 'type': 'expense'},
      {'id': 'cat_gaji', 'name': 'Pemasukan Mingguan', 'icon': 0xe4a5, 'color': 0xFF6BD59A, 'type': 'income'},
    ];

    final catBox = Hive.box(DatabaseService.categoriesBox);
    await catBox.clear();
    for (var i = 0; i < cats.length; i++) {
      await catBox.put(cats[i]['id'], {...cats[i], 'displayOrder': i});
    }

    // ---------------------------------------------------------------
    // Target — barang yang selama ini tidak pernah kesampaian.
    // ---------------------------------------------------------------
    final goalBox = Hive.box(DatabaseService.goalsBox);
    await goalBox.put('goal_casing', {
      'id': 'goal_casing',
      'name': 'Casing HP',
      'icon': 0xe1d0, // phone_iphone
      'color': 0xFF8CB6E0,
      'targetAmount': 250000.0,
      'currentAmount': 0.0,
      'createdAt': now.toIso8601String(),
      'deadline':
          thisWeek.add(const Duration(days: 5)).toIso8601String(),
      'description': 'Casing yang diincar sejak lama. Rp 25.000 tiap minggu.',
    });
    await goalBox.put('goal_sparepart', {
      'id': 'goal_sparepart',
      'name': 'Sparepart Motor',
      'icon': 0xe58b, // build
      'color': 0xFFFFC46B,
      'targetAmount': 400000.0,
      'currentAmount': 0.0,
      'createdAt': now.toIso8601String(),
      'deadline':
          thisWeek.add(const Duration(days: 61)).toIso8601String(),
      'description': 'Rantai + kampas rem. Rp 50.000 tiap minggu, 8 minggu.',
    });

    // ---------------------------------------------------------------
    // Anggaran per kategori, per minggu.
    // ---------------------------------------------------------------
    final budgetBox = Hive.box(DatabaseService.budgetsBox);
    final budgets = {
      'cat_makan': 140000.0,
      'cat_jajan': 50000.0,
      'cat_transport': 40000.0,
      'cat_pulsa': 25000.0,
    };
    var bi = 0;
    for (final entry in budgets.entries) {
      await budgetBox.put('budget_$bi', {
        'id': 'budget_$bi',
        'categoryId': entry.key,
        'amount': entry.value,
        'period': 'weekly',
        'createdAt': now.toIso8601String(),
      });
      bi++;
    }

    // ---------------------------------------------------------------
    // Rencana mingguan yang disimpan di profil.
    // ---------------------------------------------------------------
    Map<String, dynamic> profile;
    try {
      profile = DatabaseService.getProfile();
    } catch (_) {
      profile = {'name': 'Fiqih', 'email': '', 'phone': ''};
    }
    profile['name'] = profile['name'] ?? 'Fiqih';
    profile['weeklyPlan'] = {
      'weeklyIncomeTarget': 300000.0,
      'weeklySpendLimit': 275000.0, // 300.000 - 25.000 disisihkan
      'autoSaveEnabled': true,
      'autoSaveAmount': 25000.0,
      'autoSaveGoalId': 'goal_casing',
      'weekStartsOn': DateTime.monday,
    };
    await Hive.box(DatabaseService.profileBox)
        .put('user_profile', profile);

    // ---------------------------------------------------------------
    // Transaksi: pola 8 minggu ke belakang.
    //
    // Minggu berjalan sengaja hanya sampai hari ini, karena minggu yang belum
    // selesai tidak boleh punya pengeluaran masa depan — kalau diisi penuh,
    // grafiknya berbohong.
    // ---------------------------------------------------------------
    final txBox = Hive.box(DatabaseService.transactionsBox);
    var seq = 0;
    final day = DateTime(now.year, now.month, now.day);

    for (var w = weeks - 1; w >= 0; w--) {
      final weekStart = thisWeek.subtract(Duration(days: 7 * w));
      final isCurrentWeek = w == 0;
      final lastDay = isCurrentWeek ? day : weekStart.add(const Duration(days: 6));

      Future<void> add({
        required String type,
        required String walletId,
        required double amount,
        required String? categoryId,
        required String description,
        required DateTime at,
        String? goalId,
      }) async {
        if (at.isAfter(lastDay) || at.isAfter(day)) return;
        final id = 'tx_sim_${seq++}';
        await txBox.put(id, {
          'id': id,
          'type': type,
          'walletId': walletId,
          'destinationWalletId': null,
          'categoryId': categoryId,
          'goalId': goalId,
          'amount': amount,
          'description': description,
          'attachmentPath': null,
          'dateTime': at.toIso8601String(),
          'isRecurring': false,
          'recurringPeriod': null,
          'createdAt': at.toIso8601String(),
        });
      }

      // Pemasukan: dua-duanya masuk di hari yang sama.
      await add(
        type: 'income',
        walletId: 'wallet_bank',
        amount: 150000,
        categoryId: 'cat_gaji',
        description: 'Pemasukan mingguan ke rekening',
        at: weekStart.add(const Duration(hours: 8)),
      );
      await add(
        type: 'income',
        walletId: 'wallet_cash',
        amount: 150000,
        categoryId: 'cat_gaji',
        description: 'Pemasukan mingguan tunai',
        at: weekStart.add(const Duration(hours: 9)),
      );

      // Satu-satunya perubahan kebiasaan: sisihkan dulu, baru belanja.
      await add(
        type: 'goal_deposit',
        walletId: 'wallet_bank',
        amount: 25000,
        categoryId: null,
        goalId: 'goal_casing',
        description: 'Sisihan otomatis',
        at: weekStart.add(const Duration(hours: 10)),
      );

      // Sisanya habis untuk hidup. Angkanya sengaja beragam supaya
      // bukan garis lurus yang jelas palsu.
      final jitter = [0, 4000, -3000, 6000, -5000, 2000, -1000, 5000][w % 8];
      final food = [
        [35000, 30000, 28000, 32000, 15000, 20000, 25000],
        [30000, 33000, 27000, 29000, 18000, 22000, 26000],
        [38000, 28000, 31000, 26000, 17000, 24000, 23000],
        [32000, 31000, 29000, 30000, 16000, 21000, 24000],
      ][w % 4];

      for (var d = 0; d < 7; d++) {
        final at = weekStart.add(Duration(days: d, hours: 12));
        await add(
          type: 'expense',
          walletId: d.isEven ? 'wallet_cash' : 'wallet_bank',
          amount: (food[d] + jitter).toDouble(),
          categoryId: 'cat_makan',
          description: 'Makan',
          at: at,
        );
      }

      // Jajan: kecil-kecil tapi yang paling banyak mencuri sisa.
      for (final spec in [
        [1, 12000, 'Kopi'],
        [3, 10000, 'Snack'],
        [5, 15000, 'Jajan sore'],
      ]) {
        await add(
          type: 'expense',
          walletId: 'wallet_cash',
          amount: (spec[1] as int).toDouble(),
          categoryId: 'cat_jajan',
          description: spec[2] as String,
          at: weekStart.add(Duration(days: spec[0] as int, hours: 16)),
        );
      }

      // Transport + pulsa: dua-duanya nggak bisa dihindari.
      await add(
        type: 'expense',
        walletId: 'wallet_cash',
        amount: 20000,
        categoryId: 'cat_transport',
        description: 'Bensin / ojek',
        at: weekStart.add(const Duration(days: 2, hours: 7)),
      );
      await add(
        type: 'expense',
        walletId: 'wallet_cash',
        amount: 18000,
        categoryId: 'cat_transport',
        description: 'Ojek pulang',
        at: weekStart.add(const Duration(days: 5, hours: 18)),
      );
      await add(
        type: 'expense',
        walletId: 'wallet_bank',
        amount: 20000,
        categoryId: 'cat_pulsa',
        description: 'Paket data',
        at: weekStart.add(const Duration(days: 4, hours: 20)),
      );
    }

    await _recalculateWalletBalances();
  }

  /// Saldo awal tiap wallet.
  ///
  /// Bukan nol: pola pengeluaran di atas memang lebih besar dari pemasukan
  /// tunai tiap minggu (jajan + makan harian + transport > Rp 150.000 tunai),
  /// jadi kalau semua wallet mulai dari nol, saldo Cash jadi minus setelah
  /// beberapa minggu. Orang sungguhan selalu punya uang di tangan; angkanya
  /// di sini menjaga simulasi tetap masuk akal tanpa mengubah ceritanya.
  static const Map<String, double> _startingBalances = {
    'wallet_bank': 200000.0,
    'wallet_cash': 300000.0,
    'wallet_tabungan': 0.0,
  };

  /// Sama seperti `_updateWalletBalances`, tapi dijalankan sekali untuk semua
  /// transaksi simulasi — supaya saldo wallet konsisten sejak awal.
  static Future<void> _recalculateWalletBalances() async {
    final wallets = Map<String, double>.from(_startingBalances);
    final goals = <String, double>{};

    for (final tx in DatabaseService.getTransactions()) {
      final amount = (tx['amount'] as num).toDouble();
      final walletId = tx['walletId'] as String?;
      switch (tx['type']) {
        case 'income':
          if (walletId != null && wallets.containsKey(walletId)) {
            wallets[walletId] = wallets[walletId]! + amount;
          }
          break;
        case 'expense':
          if (walletId != null && wallets.containsKey(walletId)) {
            wallets[walletId] = wallets[walletId]! - amount;
          }
          break;
        case 'goal_deposit':
          if (walletId != null && wallets.containsKey(walletId)) {
            wallets[walletId] = wallets[walletId]! - amount;
          }
          final goalId = tx['goalId'] as String?;
          if (goalId != null) {
            goals[goalId] = (goals[goalId] ?? 0) + amount;
          }
          break;
        case 'goal_withdraw':
          if (walletId != null && wallets.containsKey(walletId)) {
            wallets[walletId] = wallets[walletId]! + amount;
          }
          final goalId = tx['goalId'] as String?;
          if (goalId != null) {
            goals[goalId] = (goals[goalId] ?? 0) - amount;
          }
          break;
      }
    }

    final walletBox = Hive.box(DatabaseService.walletsBox);
    for (final entry in wallets.entries) {
      final w = Map<String, dynamic>.from(walletBox.get(entry.key));
      w['balance'] = entry.value;
      await walletBox.put(entry.key, w);
    }

    final goalBox = Hive.box(DatabaseService.goalsBox);
    for (final goal in DatabaseService.getGoals()) {
      final id = goal['id'] as String;
      final g = Map<String, dynamic>.from(goal);
      g['currentAmount'] = goals[id] ?? 0.0;
      await goalBox.put(id, g);
    }
  }

  static DateTime _startOfWeek(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    return day.subtract(Duration(days: d.weekday - DateTime.monday));
  }
}
