import 'package:flutter/material.dart';
import 'services/app_strings.dart';
import 'services/database_service.dart';
import 'services/shared_ledger.dart';
import 'services/shared_sync.dart';
import 'services/sync_config.dart';
import 'theme/sanity_theme.dart';
import 'add_goal_page.dart';
import 'goal_detail_page.dart';
import 'shared_goal_page.dart';

class GoalsPage extends StatefulWidget {
  const GoalsPage({super.key});

  @override
  State<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<GoalsPage> {
  List<Map<String, dynamic>> goals = [];
  List<SharedGoal> sharedGoals = [];
  double totalGoalsAmount = 0;
  double totalGoalsTarget = 0;

  @override
  void initState() {
    super.initState();
    _loadGoals();
    _syncShared(quiet: true);
  }

  void _loadGoals() {
    setState(() {
      goals = DatabaseService.getGoals();
      totalGoalsAmount = DatabaseService.getTotalGoalsAmount();
      totalGoalsTarget = DatabaseService.getTotalGoalsTarget();
      sharedGoals = SharedLedger.goals();
    });
  }

  /// Sinkron di belakang layar: HP dulu yang benar, server menyusul.
  Future<void> _syncShared({bool quiet = true}) async {
    if (!SyncConfig.isConfigured) return;
    try {
      await SharedSync.syncNow();
    } catch (_) {
      // diam — tetap bisa pakai data lokal
    }
    if (mounted) _loadGoals();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      // Keyboard (dialog) tidak boleh menyusutkan halaman ini — Column-nya
      // tidak scrollable, dan dulu overflow 45px waktu keyboard muncul.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            _buildHeader(),
            
            // Summary Card
            _buildSummaryCard(),

            const SizedBox(height: 24),

            // Tabungan Bareng (hanya tampil kalau server sudah diatur)
            _buildSharedSection(),

            // Goals Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.targetSavings,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFFFFFFF),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const AddGoalPage()),
                      );
                      if (result == true) _loadGoals();
                    },
                    icon: const Icon(Icons.add, color: Color(0xFFAFCBEE)),
                    label: Text(AppStrings.add, style: TextStyle(color: Color(0xFFAFCBEE))),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Goals List
            Expanded(
              child: goals.isEmpty ? _buildEmptyState() : _buildGoalsList(),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------ bareng

  Widget _buildSharedSection() {
    if (!SyncConfig.isConfigured && sharedGoals.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Icon(Icons.people_alt_rounded,
                  size: 16, color: SanityColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.sharedSavings,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: SanityColors.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (sharedGoals.isNotEmpty)
                IconButton(
                  onPressed: _createShared,
                  tooltip: AppStrings.sharedCreate,
                  icon: const Icon(Icons.add_circle_outline_rounded,
                      color: SanityColors.primary, size: 22),
                ),
              IconButton(
                onPressed: _joinShared,
                tooltip: AppStrings.sharedJoin,
                icon: const Icon(Icons.vpn_key_rounded,
                    color: SanityColors.body, size: 18),
              ),
            ],
          ),
        ),
        if (sharedGoals.isEmpty)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: SanityColors.surfaceCard,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.sharedEmptyHint,
                  style: const TextStyle(color: SanityColors.body, fontSize: 12),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _createShared,
                        icon: const Icon(Icons.add, size: 16),
                        label: Text(AppStrings.sharedCreate),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SanityColors.primary,
                          foregroundColor: SanityColors.onPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _joinShared,
                        icon: const Icon(Icons.vpn_key_rounded, size: 14),
                        label: Text(AppStrings.sharedJoin),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SanityColors.primary,
                          side: const BorderSide(color: SanityColors.secondary),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 104,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: sharedGoals.length,
              itemBuilder: (context, i) => _buildSharedCard(sharedGoals[i]),
            ),
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  Future<void> _createShared() async {
    final ok = await showCreateSharedDialog(context);
    if (ok == true) {
      _loadGoals();
      _syncShared();
    }
  }

  Future<void> _joinShared() async {
    final ok = await showJoinSharedDialog(context);
    if (ok == true) {
      _loadGoals();
      _syncShared();
    }
  }

  Widget _buildSharedCard(SharedGoal g) {
    final stat = SharedLedger.stat(g.id);
    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => SharedGoalPage(goalId: g.id)),
        );
        if (mounted) _loadGoals();
      },
      child: Container(
        width: 160,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: SanityColors.surfaceCard,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              g.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: SanityColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              'Rp ${formatRupiah(stat.total)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: SanityColors.ink,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: LinearProgressIndicator(
                value: stat.progress,
                backgroundColor: SanityColors.dividerDark,
                valueColor: const AlwaysStoppedAnimation<Color>(SanityColors.primary),
                minHeight: 4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Goals',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFFFFFFF),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF1C1C1E),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.flag, color: Color(0xFFAFCBEE), size: 24),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    final overallProgress = totalGoalsTarget > 0 
        ? (totalGoalsAmount / totalGoalsTarget * 100).clamp(0, 100) 
        : 0.0;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        // A pastel fill reads as *light*, so everything on it has to be dark.
        // White here was left over from the old saturated blue and rendered at
        // 1.7:1 — the summary was effectively invisible.
        color: SanityColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.totalProgress,
            style: TextStyle(
              color: SanityColors.onPrimary.withValues(alpha: 0.7),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              'Rp ${_formatNumber(totalGoalsAmount)}',
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: SanityColors.onPrimary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'dari Rp ${_formatNumber(totalGoalsTarget)}',
            style: TextStyle(
              color: SanityColors.onPrimary.withValues(alpha: 0.7),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 16),
          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: LinearProgressIndicator(
              value: overallProgress / 100,
              backgroundColor: SanityColors.onPrimary.withValues(alpha: 0.18),
              valueColor: AlwaysStoppedAnimation<Color>(SanityColors.onPrimary),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${overallProgress.toStringAsFixed(1)}% tercapai',
            style: TextStyle(
              color: SanityColors.onPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF1C1C1E),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.flag_outlined, size: 64, color: const Color(0xFF8E8E93)),
          ),
          const SizedBox(height: 24),
          Text(
            AppStrings.noGoalsYet,
            style: TextStyle(
              color: const Color(0xFFA1A1A6),
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.createTargetNow,
            style: TextStyle(color: const Color(0xFFA1A1A6), fontSize: 14),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddGoalPage()),
              );
              if (result == true) _loadGoals();
            },
            icon: const Icon(Icons.add, color: const Color(0xFF000000)),
            label: Text(AppStrings.createTarget, style: TextStyle(color: const Color(0xFF000000), fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFAFCBEE),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14)),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalsList() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      itemCount: goals.length,
      itemBuilder: (context, index) {
        final goal = goals[index];
        return _buildGoalCard(goal);
      },
    );
  }

  Widget _buildGoalCard(Map<String, dynamic> goal) {
    final currentAmount = goal['currentAmount'];
    final targetAmount = goal['targetAmount'];
    final progress = targetAmount > 0 
        ? (currentAmount / targetAmount * 100).clamp(0, 100) 
        : 0.0;
    final isCompleted = currentAmount >= targetAmount;

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => GoalDetailPage(goalId: goal['id']),
          ),
        );
        if (result == true) _loadGoals();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(16),
          border: isCompleted 
              ? Border.all(color: const Color(0xFF19D600), width: 2)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Color(goal['color']).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    IconData(goal['icon'], fontFamily: 'MaterialIcons'),
                    color: Color(goal['color']),
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              goal['name'],
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFFFFFFFF),
                              ),
                            ),
                          ),
                          if (isCompleted)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF19D600),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                AppStrings.goalCompleted,
                                style: TextStyle(
                                  color: const Color(0xFFFFFFFF),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Target: Rp ${_formatNumber(targetAmount)}',
                        style: TextStyle(
                          color: const Color(0xFFA1A1A6),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Progress Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: LinearProgressIndicator(
                value: progress / 100,
                backgroundColor: const Color(0xFF38383A),
                valueColor: AlwaysStoppedAnimation<Color>(
                  isCompleted ? const Color(0xFF19D600) : Color(goal['color']),
                ),
                minHeight: 10,
              ),
            ),
            
            const SizedBox(height: 12),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Rp ${_formatNumber(currentAmount)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFFFFFFF),
                  ),
                ),
                Text(
                  '${progress.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isCompleted ? const Color(0xFF19D600) : Color(goal['color']),
                  ),
                ),
              ],
            ),
            
            if (!isCompleted) ...[
              const SizedBox(height: 4),
              Text(
                'Sisa Rp ${_formatNumber(targetAmount - currentAmount)}',
                style: TextStyle(
                  color: const Color(0xFFA1A1A6),
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatNumber(double number) {
    return number.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }
}
