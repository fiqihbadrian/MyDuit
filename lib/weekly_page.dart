import 'package:flutter/material.dart';

import 'ai_chat_page.dart';
import 'services/ai_chat_controller.dart';
import 'services/database_service.dart';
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
  final TextEditingController _aiInput = TextEditingController();
  WeeklyStat? current;
  List<WeeklyStat> history = const [];
  Map<String, dynamic> plan = const {};
  List<Map<String, dynamic>> budgets = const [];
  Map<String, double> spentByCategory = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _aiInput.dispose();
    super.dispose();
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
    });
  }

  void _sendAiFromWeekly([String? preset]) {
    final controller = AiChatController.instance;
    final text = (preset ?? _aiInput.text).trim();
    if (text.isEmpty || controller.thinking || controller.isBusyAction) return;
    if (preset == null) _aiInput.clear();
    FocusScope.of(context).unfocus();
    controller.send(text);
  }

  Future<void> _openAiChat() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AiChatPage(
          onDataChanged: () {
            if (mounted) _load();
          },
        ),
      ),
    );
    if (mounted) _load();
  }

  String _aiWeeklyNote(WeeklyStat s) {
    if (s.income <= 0 && s.expense <= 0) {
      return 'Belum ada pemasukan atau pengeluaran minggu ini. '
          'Ceritakan transaksi pertamamu, nanti aku bantu atur sisanya.';
    }
    var top = '';
    if (spentByCategory.isNotEmpty) {
      var bestId = spentByCategory.keys.first;
      var bestAmount = spentByCategory[bestId] ?? 0;
      for (final e in spentByCategory.entries) {
        if (e.value > bestAmount) {
          bestId = e.key;
          bestAmount = e.value;
        }
      }
      final cat = DatabaseService.getCategory(bestId);
      final name = (cat?['name'] ?? 'kategori').toString();
      top = ' Paling banyak ke $name (Rp ${_rp(bestAmount)}).';
    }
    if (s.freeToSpend < 0) {
      return 'Minggu ini sudah lewat Rp ${_rp(s.freeToSpend.abs())} '
          'dari uang yang masuk, sisa ${s.daysLeft} hari.$top';
    }
    if (s.saved <= 0) {
      return 'Sisa bebas minggu ini Rp ${_rp(s.freeToSpend)} '
          'dengan ${s.daysLeft} hari lagi. Belum ada yang disisihkan.$top';
    }
    return 'Sisa bebas minggu ini Rp ${_rp(s.freeToSpend)} '
        'dengan ${s.daysLeft} hari lagi. Sudah disisihkan Rp ${_rp(s.saved)}.$top';
  }

  Widget _aiCard(WeeklyStat s) {
    final controller = AiChatController.instance;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final thinking = controller.thinking;
        final busy = thinking || controller.isBusyAction;
        var pendingApproval = false;
        for (final m in controller.messages.reversed) {
          if (m.role == 'assistant') {
            pendingApproval = m.status == 'pending';
            break;
          }
        }
        final unread = controller.hasUnread;
        String statusText;
        Color statusColor;
        if (thinking) {
          statusText = 'AI sedang berpikir...';
          statusColor = SanityColors.primary;
        } else if (unread) {
          statusText = pendingApproval
              ? 'AI sudah menjawab · perlu persetujuan'
              : 'AI sudah menjawab';
          statusColor = SanityColors.success;
        } else if (pendingApproval) {
          statusText = 'Ada usulan menunggu persetujuan';
          statusColor = SanityColors.primary;
        } else {
          statusText = 'Siap bantu minggu ini';
          statusColor = SanityColors.stone;
        }

        return Container(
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
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: SanityColors.primary.withOpacity(0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      controller.icon,
                      size: 18,
                      color: SanityColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Asisten AI · Minggu Ini',
                      style: TextStyle(
                        color: SanityColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (thinking)
                          const SizedBox(
                            width: 10,
                            height: 10,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.8,
                              color: SanityColors.primary,
                            ),
                          )
                        else
                          Icon(
                            unread
                                ? Icons.mark_chat_unread_rounded
                                : (pendingApproval
                                      ? Icons.fact_check_outlined
                                      : Icons.chat_bubble_outline_rounded),
                            size: 11,
                            color: statusColor,
                          ),
                        const SizedBox(width: 5),
                        Text(
                          statusText,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _aiWeeklyNote(s),
                style: const TextStyle(
                  color: SanityColors.body,
                  fontSize: 12.8,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.fromLTRB(13, 3, 3, 3),
                decoration: BoxDecoration(
                  color: SanityColors.canvas,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: SanityColors.hairline),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _aiInput,
                        minLines: 1,
                        maxLines: 3,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendAiFromWeekly(),
                        style: const TextStyle(
                          color: SanityColors.ink,
                          fontSize: 13,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Tanya AI soal minggu ini...',
                          hintStyle: TextStyle(
                            color: SanityColors.stone,
                            fontSize: 12.5,
                          ),
                          filled: false,
                          isDense: true,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 11),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: busy ? null : () => _sendAiFromWeekly(),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: busy
                              ? SanityColors.stone
                              : SanityColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: busy
                            ? const Padding(
                                padding: EdgeInsets.all(10),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: SanityColors.onPrimary,
                                ),
                              )
                            : const Icon(
                                Icons.arrow_upward_rounded,
                                color: SanityColors.onPrimary,
                                size: 19,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _aiQuickChip('Ringkas minggu ini'),
                  _aiQuickChip('Cara nabung minggu ini'),
                ],
              ),
              if (controller.messages.isNotEmpty)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _openAiChat,
                    icon: const Icon(Icons.open_in_full_rounded, size: 14),
                    label: Text(unread ? 'Lihat jawaban' : 'Buka chat'),
                    style: TextButton.styleFrom(
                      foregroundColor: SanityColors.primary,
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _aiQuickChip(String text) {
    final controller = AiChatController.instance;
    final blocked = controller.thinking || controller.isBusyAction;
    return InkWell(
      onTap: blocked ? null : () => _sendAiFromWeekly(text),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: SanityColors.canvas,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: SanityColors.hairline),
        ),
        child: Text(
          text,
          style: const TextStyle(color: SanityColors.body, fontSize: 11.5),
        ),
      ),
    );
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
                100,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _weekBadge(current!),
                  const SizedBox(height: SanitySpacing.lg),
                  _aiCard(current!),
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
              const Icon(
                Icons.calendar_today_outlined,
                size: 13,
                color: SanityColors.stone,
              ),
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
    final headline = positive ? 'Rp ${_rp(free)}' : '-Rp ${_rp(free.abs())}';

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
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 7,
        child: Row(
          children: [
            Expanded(
              flex: (spendPart * 1000).round().clamp(1, 1000),
              child: ColoredBox(
                color: SanityColors.onPrimary.withValues(alpha: 0.75),
              ),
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

    return Column(children: [for (final b in ordered) _budgetRow(b)]);
  }

  Widget _budgetRow(Map<String, dynamic> budget) {
    final catId = budget['categoryId'] as String?;
    final cat = catId == null ? null : DatabaseService.getCategory(catId);
    final limit = (budget['amount'] as num).toDouble();
    final spent = catId == null ? 0.0 : (spentByCategory[catId] ?? 0.0);
    final ratio = limit > 0 ? spent / limit : 0.0;
    final over = spent > limit;
    final remaining = limit - spent;

    final color = Color(cat?['color'] ?? 0xFF8E8E93);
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
                IconData(
                  cat?['icon'] ?? Icons.category.codePoint,
                  fontFamily: 'MaterialIcons',
                ),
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
            borderRadius: BorderRadius.circular(14),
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
        : recentSaves.fold<double>(0, (a, b) => a + b.saved) /
              recentSaves.length;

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
              Container(width: 1, height: 32, color: SanityColors.hairline),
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
              IconData(
                goal['icon'] ?? Icons.flag.codePoint,
                fontFamily: 'MaterialIcons',
              ),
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
          borderRadius: BorderRadius.circular(14),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 5,
            backgroundColor: SanityColors.hairline,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        const SizedBox(height: SanitySpacing.xs + 2),
        Text(
          ratio >= 1 ? 'Target tercapai' : 'Dengan pola ini: $weeksToGoal',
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
                          _bar(
                            s.expense / maxVal,
                            SanityColors.danger,
                            'keluar',
                          ),
                          const SizedBox(height: 1.5),
                          _bar(
                            s.income / maxVal,
                            SanityColors.primary.withValues(alpha: 0.55),
                            'masuk',
                          ),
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
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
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

  String _rp(double v) => v
      .abs()
      .toStringAsFixed(0)
      .replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]}.',
      );
}
