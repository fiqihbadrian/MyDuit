import 'package:flutter/material.dart';

import 'services/database_service.dart';
import 'services/simulation_seeder.dart';
import 'services/weekly_cycle.dart';
import 'theme/sanity_theme.dart';

/// "Minggu Ini"
///
/// Halaman ini menjawab satu pertanyaan yang seluruh aplikasi ini belum pernah
/// jawab: uang yang masuk minggu ini, habis ke mana, dan berapa yang benar-benar
/// bisa disisihkan.
///
/// Prinsipnya: jangan tampilkan total besar yang tidak berarti apa-apa. Yang
/// ditampilkan adalah (1) sisa bebas minggu ini, (2) penyebab utamanya, dan
/// (3) satu tindakan kecil yang mengubah hasil akhirnya.
class WeeklyPage extends StatefulWidget {
  const WeeklyPage({super.key});

  @override
  State<WeeklyPage> createState() => _WeeklyPageState();
}

class _WeeklyPageState extends State<WeeklyPage> {
  WeeklyStat? current;
  List<WeeklyStat> history = const [];
  Map<String, dynamic> plan = const {};
  List<Map<String, dynamic>> budgets = const [];
  Map<String, double> spentByCategory = const {};
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final now = DateTime.now();
    final weekStart = WeeklyCycle.startOfWeek(now);

    final all = DatabaseService.getTransactions();
    final weekTx = all.where((tx) {
      final raw = tx['dateTime'] ?? tx['createdAt'];
      final d = raw == null ? null : DateTime.tryParse(raw.toString());
      return d != null && WeeklyCycle.isInWeek(d, weekStart);
    }).toList();

    final spent = <String, double>{};
    for (final tx in weekTx) {
      if (tx['type'] != 'expense') continue;
      final catId = tx['categoryId'];
      if (catId is! String) continue;
      spent[catId] = (spent[catId] ?? 0) + (tx['amount'] as num).toDouble();
    }

    setState(() {
      current = WeeklyCycle.stat(weekStart);
      history = WeeklyCycle.recent(8, now: now);
      plan = DatabaseService.getWeeklyPlan();
      budgets = DatabaseService.getBudgets();
      spentByCategory = spent;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SanityColors.surfaceDark,
      appBar: AppBar(
        title: const Text('Minggu Ini'),
        backgroundColor: SanityColors.surfaceDark,
        foregroundColor: SanityColors.ink,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Isi data simulasi',
            icon: const Icon(Icons.auto_awesome_outlined, size: 20),
            onPressed: _loading ? null : _confirmSeed,
          ),
          IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            onPressed: _load,
          ),
        ],
      ),
      body: current == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                SanitySpacing.lg,
                SanitySpacing.sm,
                SanitySpacing.lg,
                SanitySpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _weekBadge(current!),
                  const SizedBox(height: SanitySpacing.lg),
                  _verdictCard(current!),
                  const SizedBox(height: SanitySpacing.xl),
                  _sectionTitle('Uang minggu ini habis ke mana'),
                  const SizedBox(height: SanitySpacing.md),
                  _breakdownSection(),
                  const SizedBox(height: SanitySpacing.xl),
                  _sectionTitle('Cara menyisihkan'),
                  const SizedBox(height: SanitySpacing.md),
                  _planCard(current!),
                  const SizedBox(height: SanitySpacing.xl),
                  _sectionTitle('8 minggu terakhir'),
                  const SizedBox(height: SanitySpacing.md),
                  _historyChart(),
                ],
              ),
            ),
    );
  }

  // ------------------------------------------------------------------

  Widget _weekBadge(WeeklyStat s) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: SanitySpacing.md,
            vertical: SanitySpacing.xs + 1,
          ),
          decoration: BoxDecoration(
            color: SanityColors.surfaceCard,
            borderRadius: SanityRadius.fullAll,
            border: Border.all(color: SanityColors.hairline),
          ),
          child: Row(
            children: [
              const Icon(Icons.calendar_today_outlined,
                  size: 13, color: SanityColors.stone),
              const SizedBox(width: SanitySpacing.xs + 2),
              Text(
                WeeklyCycle.label(s.weekStart),
                style: SanityType.bodySm().copyWith(
                  fontSize: 12.5,
                  color: SanityColors.body,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: SanitySpacing.sm),
        Text(
          s.daysLeft > 0 ? '${s.daysLeft} hari lagi' : 'minggu selesai',
          style: SanityType.bodySm().copyWith(
            fontSize: 12.5,
            color: SanityColors.stone,
          ),
        ),
      ],
    );
  }

  /// Kartu utama: bukan "total saldo", tapi "sisa bebas minggu ini".
  ///
  /// Angka ini yang selama ini tidak pernah muncul di aplikasi mana pun,
  /// padahal inilah yang menentukan apakah casing HP kebeli atau tidak.
  Widget _verdictCard(WeeklyStat s) {
    final free = s.freeToSpend;
    final positive = free >= 0;
    final headline = positive
        ? 'Rp ${_rp(free)}'
        : '-Rp ${_rp(free.abs())}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SanitySpacing.xl),
      decoration: BoxDecoration(
        color: SanityColors.primary,
        borderRadius: BorderRadius.circular(SanityRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            positive ? 'Masih bisa dipakai' : 'Sudah lewat batas',
            style: SanityType.bodySm().copyWith(
              color: SanityColors.onPrimary.withValues(alpha: 0.65),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: SanitySpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              headline,
              maxLines: 1,
              style: SanityType.headingLg().copyWith(
                color: SanityColors.onPrimary,
                fontSize: 36,
              ),
            ),
          ),
          const SizedBox(height: SanitySpacing.lg),
          Row(
            children: [
              _miniStat('Masuk', s.income),
              _miniStat('Keluar', s.expense),
              _miniStat('Disisihkan', s.saved),
            ],
          ),
          const SizedBox(height: SanitySpacing.lg),
          // Bar tiga lapis: masuk -> keluar -> disisihkan. Kalau porsi
          // "disisihkan" kelihatan tipis, itu justru pesan yang mau disampaikan.
          _flowBar(s),
        ],
      ),
    );
  }

  Widget _miniStat(String label, double value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: SanityType.bodySm().copyWith(
              fontSize: 11.5,
              color: SanityColors.onPrimary.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              'Rp ${_rp(value)}',
              maxLines: 1,
              style: SanityType.bodyMd().copyWith(
                color: SanityColors.onPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _flowBar(WeeklyStat s) {
    final total = s.income > 0 ? s.income : 1.0;
    final spendPart = (s.expense / total).clamp(0.0, 1.0);
    final savePart = (s.saved / total).clamp(0.0, 1.0 - spendPart);

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 7,
        child: Row(
          children: [
            Expanded(
              flex: (spendPart * 1000).round().clamp(1, 1000),
              child: ColoredBox(color: SanityColors.onPrimary.withValues(alpha: 0.75)),
            ),
            Expanded(
              flex: (savePart * 1000).round().clamp(0, 1000),
              child: ColoredBox(color: SanityColors.onPrimary),
            ),
            Expanded(
              flex: ((1 - spendPart - savePart) * 1000).round().clamp(0, 1000),
              child: ColoredBox(
                color: SanityColors.onPrimary.withValues(alpha: 0.18),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------------

  /// Daftar kategori dengan bar anggaran.
  ///
  /// Bar yang penuh = minggu itu sudah habis di kategori tersebut. Warnanya
  /// berubah hanya ketika *benar-benar* lewat batas, bukan sekadar mendekati,
  /// supaya peringatan tetap punya arti.
  Widget _breakdownSection() {
    if (budgets.isEmpty) {
      return _emptyNote(
        'Belum ada anggaran per kategori.\n'
        'Tanpa batas per kategori, tidak ada yang menahan jajan.',
      );
    }

    // Urutkan dari yang paling menghabiskan uang.
    final ordered = budgets.toList()
      ..sort((a, b) {
        final sa = spentByCategory[a['categoryId']] ?? 0;
        final sb = spentByCategory[b['categoryId']] ?? 0;
        return sb.compareTo(sa);
      });

    return Column(
      children: [
        for (final b in ordered) _budgetRow(b),
      ],
    );
  }

  Widget _budgetRow(Map<String, dynamic> budget) {
    final catId = budget['categoryId'] as String?;
    final cat = catId == null ? null : DatabaseService.getCategory(catId);
    final limit = (budget['amount'] as num).toDouble();
    final spent = catId == null ? 0.0 : (spentByCategory[catId] ?? 0.0);
    final ratio = limit > 0 ? spent / limit : 0.0;
    final over = spent > limit;
    final remaining = limit - spent;

    final color = Color(cat?['color'] ?? 0xFF797979);
    final barColor = over ? SanityColors.danger : color;

    return Container(
      margin: const EdgeInsets.only(bottom: SanitySpacing.sm),
      padding: const EdgeInsets.all(SanitySpacing.lg - 2),
      decoration: BoxDecoration(
        color: SanityColors.surfaceCard,
        borderRadius: BorderRadius.circular(SanityRadius.lg),
        border: Border.all(
          color: over
              ? SanityColors.danger.withValues(alpha: 0.45)
              : SanityColors.hairline,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                IconData(cat?['icon'] ?? Icons.category.codePoint,
                    fontFamily: 'MaterialIcons'),
                size: 18,
                color: color,
              ),
              const SizedBox(width: SanitySpacing.sm + 2),
              Expanded(
                child: Text(
                  cat?['name'] ?? 'Tanpa kategori',
                  style: SanityType.bodyMd().copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                'Rp ${_rp(spent)}',
                style: SanityType.bodyMd().copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: over ? SanityColors.danger : SanityColors.ink,
                ),
              ),
              Text(
                ' / ${_rp(limit)}',
                style: SanityType.bodySm().copyWith(
                  fontSize: 12.5,
                  color: SanityColors.stone,
                ),
              ),
            ],
          ),
          const SizedBox(height: SanitySpacing.sm + 2),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: SanityColors.hairline,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: SanitySpacing.xs + 2),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              over
                  ? 'Lewat Rp ${_rp(spent - limit)}'
                  : 'Sisa Rp ${_rp(remaining)} untuk minggu ini',
              style: SanityType.bodySm().copyWith(
                fontSize: 11.5,
                color: over ? SanityColors.danger : SanityColors.stone,
                fontWeight: over ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------

  /// Bagian "cara menyisihkan": rencana otomatis + hitungan berapa minggu.
  ///
  /// Menampilkan hitungan konkret ("8 minggu lagi") jauh lebih meyakinkan
  /// daripada progres bar tanpa tanggal.
  Widget _planCard(WeeklyStat s) {
    final autoSave = (plan['autoSaveAmount'] as num?)?.toDouble() ?? 0;
    final enabled = plan['autoSaveEnabled'] as bool? ?? false;
    final goalId = plan['autoSaveGoalId'] as String?;
    final goal = DatabaseService.getGoal(goalId);
    final savedThisWeek = s.saved;

    // Proyeksi: pakai rata-rata sisihan 4 minggu terakhir, bukan angka teoretis.
    final recentSaves = history.take(4).where((h) => h.saved > 0).toList();
    final avgSave = recentSaves.isEmpty
        ? autoSave
        : recentSaves.fold<double>(0, (a, b) => a + b.saved) / recentSaves.length;

    String weeksToGoal = '—';
    if (goal != null && avgSave > 0) {
      final target = (goal['targetAmount'] as num).toDouble();
      final now = (goal['currentAmount'] as num).toDouble();
      final left = (target - now).clamp(0.0, double.infinity);
      final weeks = (left / avgSave).ceil();
      weeksToGoal = weeks <= 0 ? 'sudah cukup' : '$weeks minggu lagi';
    }

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(SanitySpacing.lg),
          decoration: BoxDecoration(
            color: SanityColors.surfaceCard,
            borderRadius: BorderRadius.circular(SanityRadius.lg),
            border: Border.all(color: SanityColors.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    enabled ? Icons.autorenew : Icons.pause_circle_outline,
                    size: 18,
                    color: enabled ? SanityColors.primary : SanityColors.stone,
                  ),
                  const SizedBox(width: SanitySpacing.sm),
                  Expanded(
                    child: Text(
                      enabled
                          ? 'Sisihkan Rp ${_rp(autoSave)} otomatis tiap minggu'
                          : 'Sisihan otomatis sedang mati',
                      style: SanityType.bodyMd().copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (goal != null) ...[
                const SizedBox(height: SanitySpacing.md),
                _goalProgress(goal, avgSave, weeksToGoal),
              ],
              if (!enabled) ...[
                const SizedBox(height: SanitySpacing.md),
                Text(
                  'Pemasukan datang per minggu, jadi sisihan harus dipotong '
                  'di hari yang sama — bukan menunggu sisa di akhir minggu. '
                  'Sisa akhir minggu tidak pernah ada.',
                  style: SanityType.bodySm().copyWith(
                    fontSize: 12.5,
                    color: SanityColors.body,
                    height: 1.45,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: SanitySpacing.sm + 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(SanitySpacing.lg),
          decoration: BoxDecoration(
            color: SanityColors.surfaceCard,
            borderRadius: BorderRadius.circular(SanityRadius.lg),
            border: Border.all(color: SanityColors.hairline),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Minggu ini kamu sisihkan',
                      style: SanityType.bodySm().copyWith(
                        fontSize: 12,
                        color: SanityColors.stone,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Rp ${_rp(savedThisWeek)}',
                      style: SanityType.bodyMd().copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: savedThisWeek > 0
                            ? SanityColors.success
                            : SanityColors.danger,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 32,
                color: SanityColors.hairline,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: SanitySpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rata-rata 4 minggu',
                        style: SanityType.bodySm().copyWith(
                          fontSize: 12,
                          color: SanityColors.stone,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Rp ${_rp(avgSave)}',
                        style: SanityType.bodyMd().copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _goalProgress(
    Map<String, dynamic> goal,
    double avgSave,
    String weeksToGoal,
  ) {
    final target = (goal['targetAmount'] as num).toDouble();
    final current = (goal['currentAmount'] as num).toDouble();
    final ratio = target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0;
    final color = Color(goal['color'] ?? 0xFFAFCBEE);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              IconData(goal['icon'] ?? Icons.flag.codePoint,
                  fontFamily: 'MaterialIcons'),
              size: 15,
              color: color,
            ),
            const SizedBox(width: SanitySpacing.xs + 2),
            Expanded(
              child: Text(
                goal['name'] as String,
                style: SanityType.bodySm().copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: SanityColors.ink,
                ),
              ),
            ),
            Text(
              'Rp ${_rp(current)} / ${_rp(target)}',
              style: SanityType.bodySm().copyWith(
                fontSize: 12,
                color: SanityColors.body,
              ),
            ),
          ],
        ),
        const SizedBox(height: SanitySpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 5,
            backgroundColor: SanityColors.hairline,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        const SizedBox(height: SanitySpacing.xs + 2),
        Text(
          ratio >= 1
              ? 'Target tercapai'
              : 'Dengan pola ini: $weeksToGoal',
          style: SanityType.bodySm().copyWith(
            fontSize: 12,
            color: ratio >= 1 ? SanityColors.success : SanityColors.stone,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------------

  /// Grafik batang 8 minggu.
  ///
  /// Sengaja batang, bukan garis: yang perlu dilihat di sini adalah
  /// "minggu mana yang bocor", dan batang membuat perbandingan antar minggu
  /// langsung terbaca tanpa perlu membaca sumbu.
  Widget _historyChart() {
    final stats = history.reversed.toList(); // terlama -> terbaru
    if (stats.isEmpty) {
      return _emptyNote('Belum ada data mingguan.');
    }
    // Skala bersama, bukan per-batang.
    //
    // Tiap batang dulu diskalakan sendiri-sendiri ke tinggi maksimum, jadi
    // tiga batang bertumpuk bisa memakan tiga kali tinggi kotaknya dan
    // RenderFlex meluap. Sekarang tinggi total ketiga batang (masuk + keluar
    // + disisihkan) yang dipakai sebagai penyebut, sehingga jumlahnya selalu
    // pas di dalam kotak.
    final totals = stats.map((s) => s.income + s.expense + s.saved).toList();
    final maxVal = totals.fold<double>(1, (a, b) => b > a ? b : a);

    return Container(
      padding: const EdgeInsets.fromLTRB(
        SanitySpacing.lg,
        SanitySpacing.lg,
        SanitySpacing.lg,
        SanitySpacing.md,
      ),
      decoration: BoxDecoration(
        color: SanityColors.surfaceCard,
        borderRadius: BorderRadius.circular(SanityRadius.lg),
        border: Border.all(color: SanityColors.hairline),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 108,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final s in stats)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          _bar(s.saved / maxVal, SanityColors.success, 'sisih'),
                          const SizedBox(height: 1.5),
                          _bar(s.expense / maxVal, SanityColors.danger, 'keluar'),
                          const SizedBox(height: 1.5),
                          _bar(s.income / maxVal,
                              SanityColors.primary.withValues(alpha: 0.55),
                              'masuk'),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: SanitySpacing.sm),
          Row(
            children: [
              for (final s in stats)
                Expanded(
                  child: Text(
                    '${s.weekStart.day}',
                    textAlign: TextAlign.center,
                    style: SanityType.bodySm().copyWith(
                      fontSize: 10,
                      color: SanityColors.stone,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: SanitySpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legendDot(SanityColors.primary.withValues(alpha: 0.55), 'masuk'),
              const SizedBox(width: SanitySpacing.md),
              _legendDot(SanityColors.danger, 'keluar'),
              const SizedBox(width: SanitySpacing.md),
              _legendDot(SanityColors.success, 'disisihkan'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bar(double ratio, Color color, String semantics) {
    return Tooltip(
      message: semantics,
      child: Container(
        // Tiga batang berbagi tinggi 108px, jadi pagu tiap batang ~33px -
        // bukan 74px. Dengan 74px per batang, satu minggu bisa memakan 222px
        // dan RenderFlex meluap.
        height: (ratio.clamp(0.0, 1.0) * 33).clamp(1.5, 33.0),
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
        ),
      ),
    );
  }
  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: SanitySpacing.xs + 2),
        Text(
          label,
          style: SanityType.bodySm().copyWith(
            fontSize: 11,
            color: SanityColors.stone,
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------------

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: SanityType.bodyMd().copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
    );
  }

  Widget _emptyNote(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SanitySpacing.lg),
      decoration: BoxDecoration(
        color: SanityColors.surfaceCard,
        borderRadius: BorderRadius.circular(SanityRadius.lg),
        border: Border.all(color: SanityColors.hairline),
      ),
      child: Text(
        text,
        style: SanityType.bodySm().copyWith(
          fontSize: 12.5,
          color: SanityColors.body,
          height: 1.45,
        ),
      ),
    );
  }

  // ------------------------------------------------------------------

  Future<void> _confirmSeed() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: SanityColors.surfaceCard,
        title: Text('Isi data simulasi?', style: SanityType.bodyMd()),
        content: Text(
          'Akan menghapus transaksi, target, anggaran, dan wallet yang ada, '
          'lalu mengisi 8 minggu contoh:\n\n'
          '• Rp 150.000 ke rekening + Rp 150.000 tunai tiap minggu\n'
          '• Habis untuk makan, jajan, transport, pulsa\n'
          '• Rp 25.000 disisihkan untuk casing HP\n\n'
          'Data asli akan hilang. Lanjutkan?',
          style: SanityType.bodySm().copyWith(
            color: SanityColors.body,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Batal', style: SanityType.bodySm()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(
              'Isi simulasi',
              style: SanityType.bodySm().copyWith(
                color: SanityColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _loading = true);
    await SimulationSeeder.seed();
    if (!mounted) return;
    _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Data simulasi 8 minggu sudah diisi'),
        backgroundColor: SanityColors.success,
      ),
    );
  }

  String _rp(double v) => v
      .abs()
      .toStringAsFixed(0)
      .replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]}.',
      );
}
