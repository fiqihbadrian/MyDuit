import 'app_strings.dart';
import 'database_service.dart';

/// Pembantu siklus mingguan.
///
/// Semua angka di aplikasi ini dibaca bulanan (`getMonthlyIncome`), padahal
/// pemasukan user datang per minggu. Modul ini menyediakan batas minggu
/// (Senin 00:00 sampai Minggu 23:59) dan agregat per minggu, supaya layar
/// "Minggu Ini" bisa menjawab pertanyaan sebenarnya: sisa berapa minggu ini,
/// dan sudah nabung berapa.
class WeeklyCycle {
  const WeeklyCycle._();

  /// Awal minggu (Senin) pukul 00:00 dari tanggal apa pun.
  static DateTime startOfWeek(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    return day.subtract(Duration(days: d.weekday - DateTime.monday));
  }

  /// Akhir minggu inklusif, Minggu 23:59:59.
  static DateTime endOfWeek(DateTime d) =>
      startOfWeek(d).add(const Duration(days: 7)).subtract(const Duration(seconds: 1));

  static bool isInWeek(DateTime d, DateTime weekStart) {
    final end = weekStart.add(const Duration(days: 7));
    return !d.isBefore(weekStart) && d.isBefore(end);
  }

  /// Label rentang minggu, mis. "24 – 30 Nov".
  ///
  /// Nama bulan diambil dari `AppStrings`, bukan `DateFormat('id_ID')`:
  /// locale data intl tidak pernah diinisialisasi di app ini, dan memanggil
  /// `initializeDateFormatting` di sini akan melempar exception saat build
  /// pertama. AppStrings sudah punya daftar bulan dua bahasa sejak awal.
  static String label(DateTime weekStart) {
    final end = weekStart.add(const Duration(days: 6));
    final sameMonth = weekStart.month == end.month;
    final m1 = '${weekStart.day} ${AppStrings.getMonthName(weekStart.month)}';
    final m2 = sameMonth
        ? '${end.day}'
        : '${end.day} ${AppStrings.getMonthName(end.month)}';
    return '$m1 – $m2';
  }

  static List<Map<String, dynamic>> _transactionsInWeek(DateTime weekStart) {
    final txs = DatabaseService.getTransactions();
    return txs.where((tx) {
      final raw = tx['dateTime'] ?? tx['createdAt'];
      final d = raw == null ? null : DateTime.tryParse(raw.toString());
      return d != null && isInWeek(d, weekStart);
    }).toList();
  }

  /// Ringkasan satu minggu.
  static WeeklyStat stat(DateTime weekStart) {
    final txs = _transactionsInWeek(weekStart);

    double income = 0;
    double expense = 0;
    double saved = 0;   // goal_deposit
    double pulled = 0;  // goal_withdraw

    for (final tx in txs) {
      final amount = (tx['amount'] as num).toDouble();
      switch (tx['type']) {
        case 'income':
          income += amount;
          break;
        case 'expense':
          expense += amount;
          break;
        case 'goal_deposit':
          saved += amount;
          break;
        case 'goal_withdraw':
          pulled += amount;
          break;
      }
    }

    final net = income - expense - saved + pulled;
    final spendRatio = income > 0 ? (expense + saved) / income : 0.0;

    return WeeklyStat(
      weekStart: weekStart,
      income: income,
      expense: expense,
      saved: saved,
      pulled: pulled,
      net: net,
      spendRatio: spendRatio,
      transactionCount: txs.length,
    );
  }

  /// Beberapa minggu terakhir, terbaru dulu.
  static List<WeeklyStat> recent(int count, {DateTime? now}) {
    final current = startOfWeek(now ?? DateTime.now());
    return List.generate(
      count,
      (i) => stat(current.subtract(Duration(days: 7 * i))),
    );
  }

  /// Berapa minggu sejak `from` sampai minggu berjalan.
  static int weeksBetween(DateTime from, DateTime to) {
    final a = startOfWeek(from);
    final b = startOfWeek(to);
    return (b.difference(a).inDays / 7).round();
  }

  /// Seberapa yakin kita pada angka mingguan ini.
  ///
  /// Minggu pertama pemakaian hanya punya 1-2 transaksi, jadi rata-ratanya
  /// belum berarti apa-apa. Menyebut ini terang-terangan lebih baik daripada
  /// menyodorkan proyeksi yang terlihat presisi padahal belum.
  static String confidence(int weekCount) {
    if (weekCount < 2) return 'Belum cukup data';
    if (weekCount < 4) return 'Perkiraan awal';
    return 'Cukup stabil';
  }
}

class WeeklyStat {
  final DateTime weekStart;
  final double income;
  final double expense;
  final double saved;
  final double pulled;
  final double net;
  final double spendRatio;
  final int transactionCount;

  const WeeklyStat({
    required this.weekStart,
    required this.income,
    required this.expense,
    required this.saved,
    required this.pulled,
    required this.net,
    required this.spendRatio,
    required this.transactionCount,
  });

  bool get isEmpty => transactionCount == 0;

  /// Sisa uang yang benar-benar bebas dipakai minggu ini.
  double get freeToSpend => net;

  /// Hari tersisa di minggu ini (termasuk hari ini).
  int get daysLeft {
    final end = weekStart.add(const Duration(days: 7));
    final now = DateTime.now();
    if (now.isBefore(weekStart)) return 7;
    if (!now.isBefore(end)) return 0;
    return end.difference(DateTime(now.year, now.month, now.day)).inDays;
  }
}
