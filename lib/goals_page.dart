import 'package:flutter/material.dart';
import 'services/app_strings.dart';
import 'services/database_service.dart';
import 'theme/sanity_theme.dart';
import 'add_goal_page.dart';
import 'goal_detail_page.dart';

class GoalsPage extends StatefulWidget {
  const GoalsPage({super.key});

  @override
  State<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<GoalsPage> {
  List<Map<String, dynamic>> goals = [];
  double totalGoalsAmount = 0;
  double totalGoalsTarget = 0;

  @override
  void initState() {
    super.initState();
    _loadGoals();
  }

  void _loadGoals() {
    setState(() {
      goals = DatabaseService.getGoals();
      totalGoalsAmount = DatabaseService.getTotalGoalsAmount();
      totalGoalsTarget = DatabaseService.getTotalGoalsTarget();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0B),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            _buildHeader(),
            
            // Summary Card
            _buildSummaryCard(),
            
            const SizedBox(height: 24),
            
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
              color: const Color(0xFF212121),
              borderRadius: BorderRadius.circular(12),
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
        borderRadius: BorderRadius.circular(12),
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
            borderRadius: BorderRadius.circular(6),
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
              color: const Color(0xFF212121),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.flag_outlined, size: 64, color: const Color(0xFF797979)),
          ),
          const SizedBox(height: 24),
          Text(
            AppStrings.noGoalsYet,
            style: TextStyle(
              color: const Color(0xFFB9B9B9),
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.createTargetNow,
            style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14),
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
            icon: const Icon(Icons.add, color: const Color(0xFF0B0B0B)),
            label: Text(AppStrings.createTarget, style: TextStyle(color: const Color(0xFF0B0B0B), fontWeight: FontWeight.bold)),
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
      padding: const EdgeInsets.symmetric(horizontal: 16),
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
          color: const Color(0xFF212121),
          borderRadius: BorderRadius.circular(12),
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
                    borderRadius: BorderRadius.circular(12),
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
                                borderRadius: BorderRadius.circular(6),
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
                          color: const Color(0xFFB9B9B9),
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
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress / 100,
                backgroundColor: const Color(0xFF353535),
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
                  color: const Color(0xFFB9B9B9),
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
