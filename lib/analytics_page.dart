import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'services/database_service.dart';
import 'services/app_strings.dart';
import 'theme/sanity_theme.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  Map<String, double> categoryTotals = {};
  Map<String, int> categoryColors = {};
  Map<String, String> categoryIds = {};
  String selectedCategory = '';
  double selectedCategoryPercentage = 0.0;
  int touchedIndex = -1;
  double totalExpense = 0.0;
  double totalIncome = 0.0;
  int totalTransactions = 0;
  String selectedTab = 'expense'; // 'income', 'expense', 'net'
  
  DateTime startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime endDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    // A wallet whose only records are income would otherwise open on an empty
    // expense view, with nothing on screen hinting that the income tab is
    // where the data lives. Start on whichever side actually has records.
    final all = DatabaseService.getTransactions();
    final hasExpense = all.any((tx) => tx['type'] == 'expense');
    final hasIncome = all.any((tx) => tx['type'] == 'income');
    if (!hasExpense && hasIncome) selectedTab = 'income';
    _loadData();
  }

  void _loadData() {
    final allTransactions = DatabaseService.getTransactions();
    final categories = DatabaseService.getCategories();
    
    // Filter transactions by date range
    final transactions = allTransactions.where((tx) {
      final txDate = DateTime.parse(tx['dateTime']);
      return txDate.isAfter(startDate.subtract(const Duration(days: 1))) && 
             txDate.isBefore(endDate.add(const Duration(days: 1)));
    }).toList();
    
    categoryTotals.clear();
    categoryColors.clear();
    categoryIds.clear();
    totalExpense = 0.0;
    totalIncome = 0.0;
    totalTransactions = transactions.length;

    // Determine which type to analyze based on selected tab
    final targetType = selectedTab == 'income' ? 'income' : 'expense';
    
    // First, initialize ALL categories that have ever had transactions of target type
    final allTargetTransactions = allTransactions.where((tx) => tx['type'] == targetType).toList();
    final usedCategoryIds = allTargetTransactions.map((tx) => tx['categoryId']).toSet();
    
    for (var categoryId in usedCategoryIds) {
      final category = categories.firstWhere(
        (cat) => cat['id'] == categoryId,
        orElse: () => {'id': 'other', 'name': 'Other', 'color': 0xFFBBBBBB},
      );
      
      final categoryName = category['name'];
      categoryTotals[categoryName] = 0.0; // Initialize with 0
      categoryColors[categoryName] = category['color'];
      categoryIds[categoryName] = category['id'];
    }

    // Then calculate totals for the selected date range
    for (var tx in transactions) {
      if (tx['type'] == 'income') {
        totalIncome += tx['amount'];
        
        if (selectedTab == 'income') {
          final categoryId = tx['categoryId'];
          final category = categories.firstWhere(
            (cat) => cat['id'] == categoryId,
            orElse: () => {'id': 'other', 'name': 'Other', 'color': 0xFFBBBBBB},
          );
          
          final categoryName = category['name'];
          categoryTotals[categoryName] = (categoryTotals[categoryName] ?? 0) + tx['amount'];
        }
      } else if (tx['type'] == 'expense') {
        totalExpense += tx['amount'];
        
        if (selectedTab == 'expense') {
          final categoryId = tx['categoryId'];
          final category = categories.firstWhere(
            (cat) => cat['id'] == categoryId,
            orElse: () => {'id': 'other', 'name': 'Other', 'color': 0xFFBBBBBB},
          );
          
          final categoryName = category['name'];
          categoryTotals[categoryName] = (categoryTotals[categoryName] ?? 0) + tx['amount'];
        }
      }
    }

    // Set initial selected category (largest with transactions in current period)
    final categoriesWithTransactions = categoryTotals.entries.where((e) => e.value > 0).toList();
    if (categoriesWithTransactions.isNotEmpty) {
      final largest = categoriesWithTransactions.reduce((a, b) => a.value > b.value ? a : b);
      selectedCategory = largest.key;
      final total = selectedTab == 'income' ? totalIncome : totalExpense;
      selectedCategoryPercentage = total > 0 ? (largest.value / total) * 100 : 0;
    } else if (categoryTotals.isNotEmpty) {
      selectedCategory = categoryTotals.keys.first;
      selectedCategoryPercentage = 0.0;
    }

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0B),
      appBar: AppBar(
        title: Text(AppStrings.analytics, style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      // The date range and the tab switch stay mounted even when the selected
      // tab has no records. Hiding them behind the empty state left a user
      // whose only transaction was income stuck on "no expense data" with no
      // way to reach the income view.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildDateRangePicker(),
            const SizedBox(height: 16),
            _buildTabBoxes(),
            const SizedBox(height: 24),
            if (selectedTab == 'net') ...[
              _buildNetSummary(),
              const SizedBox(height: 24),
            ] else ...[
              _buildSectionHeader(selectedTab == 'income'
                  ? 'Pemasukan per Kategori'
                  : 'Pengeluaran per Kategori'),
              const SizedBox(height: 16),
              if (categoryTotals.isEmpty)
                _buildEmptyState()
              else ...[
                _buildDonutChartSection(),
                const SizedBox(height: 24),
                _buildInsightCard(),
                const SizedBox(height: 24),
              ],
            ],
            _buildSectionHeader('Statistik'),
            const SizedBox(height: 16),
            _buildStatisticsGrid(),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isIncome = selectedTab == 'income';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF212121),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Icon(Icons.bar_chart, size: 56, color: Color(0xFF797979)),
          const SizedBox(height: 16),
          Text(
            isIncome
                ? 'Belum ada pemasukan di periode ini'
                : 'Belum ada pengeluaran di periode ini',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFB9B9B9),
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Geser rentang tanggal di atas, atau catat transaksi baru.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF797979), fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: const Color(0xFFFFFFFF),
        ),
      ),
    );
  }

  Widget _buildTabBoxes() {
    final netAmount = totalIncome - totalExpense;
    
    return Row(
      children: [
        Expanded(
          child: _buildTabBox(
            label: 'Pemasukan',
            amount: totalIncome,
            icon: Icons.arrow_downward,
            color: const Color(0xFF19D600),
            isSelected: selectedTab == 'income',
            onTap: () {
              setState(() {
                selectedTab = 'income';
                touchedIndex = -1;
              });
              _loadData();
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildTabBox(
            label: 'Pengeluaran',
            amount: totalExpense,
            icon: Icons.arrow_upward,
            color: const Color(0xFFEF4444),
            isSelected: selectedTab == 'expense',
            onTap: () {
              setState(() {
                selectedTab = 'expense';
                touchedIndex = -1;
              });
              _loadData();
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildTabBox(
            label: 'Netto',
            amount: netAmount,
            icon: Icons.account_balance_wallet,
            color: const Color(0xFFAFCBEE),
            isSelected: selectedTab == 'net',
            onTap: () {
              setState(() {
                selectedTab = 'net';
                touchedIndex = -1;
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTabBox({
    required String label,
    required double amount,
    required IconData icon,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.2) : const Color(0xFF212121),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            // Three boxes share one row, so "Pengeluaran" and any amount past
            // five figures have to shrink rather than wrap or spill.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFFB9B9B9),
                ),
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Rp ${_formatNumber(amount.abs())}',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? color : const Color(0xFFFFFFFF),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNetSummary() {
    final netAmount = totalIncome - totalExpense;
    final isPositive = netAmount >= 0;
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF212121),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(
            isPositive ? Icons.trending_up : Icons.trending_down,
            color: isPositive ? const Color(0xFF19D600) : const Color(0xFFEF4444),
            size: 48,
          ),
          const SizedBox(height: 16),
          Text(
            'Saldo Netto',
            style: TextStyle(
              fontSize: 16,
              color: const Color(0xFFB9B9B9),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Rp ${_formatNumber(netAmount.abs())}',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: isPositive ? const Color(0xFF19D600) : const Color(0xFFEF4444),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF19D600).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.arrow_downward, color: const Color(0xFF19D600), size: 24),
                      const SizedBox(height: 8),
                      Text('Income', style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(
                        'Rp ${_formatNumber(totalIncome)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF19D600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.arrow_upward, color: const Color(0xFFEF4444), size: 24),
                      const SizedBox(height: 8),
                      Text('Expense', style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(
                        'Rp ${_formatNumber(totalExpense)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFEF4444),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDateRangePicker() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF212121),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.calendar_today, color: const Color(0xFFAFCBEE), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: _showDateRangePicker,
              child: Text(
                '${DateFormat('dd MMM yyyy').format(startDate)} - ${DateFormat('dd MMM yyyy').format(endDate)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Icon(Icons.arrow_drop_down, color: const Color(0xFFB9B9B9)),
        ],
      ),
    );
  }

  Future<void> _showDateRangePicker() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: startDate, end: endDate),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFAFCBEE),
              surface: Color(0xFF212121),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        startDate = picked.start;
        endDate = picked.end;
      });
      _loadData();
    }
  }

  Widget _buildDonutChartSection() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;
        
        if (isMobile) {
          return Column(
            children: [
              _buildDonutChart(),
              const SizedBox(height: 24),
              _buildCategoryLegend(),
            ],
          );
        } else {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: _buildDonutChart()),
              const SizedBox(width: 32),
              Expanded(flex: 3, child: _buildCategoryLegend()),
            ],
          );
        }
      },
    );
  }

  Widget _buildDonutChart() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF212121),
        borderRadius: BorderRadius.circular(12),
      ),
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(
          children: [
            if (_buildPieSections().isEmpty)
              const Center(
                child: Text(
                  'Belum ada pengeluaran',
                  style: TextStyle(color: SanityColors.stone, fontSize: 13),
                ),
              )
            else
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 80,
                  sections: _buildPieSections(),
                  pieTouchData: PieTouchData(
                    enabled: true,
                    touchCallback: (FlTouchEvent event, pieTouchResponse) {
                      if (!event.isInterestedForInteractions ||
                          pieTouchResponse == null ||
                          pieTouchResponse.touchedSection == null) {
                        setState(() => touchedIndex = -1);
                        return;
                      }
                      setState(() {
                        touchedIndex =
                            pieTouchResponse.touchedSection!.touchedSectionIndex;
                        final sortedCategories = categoryTotals.entries
                            .where((e) => e.value > 0)
                            .toList()
                          ..sort((a, b) => b.value.compareTo(a.value));
                        if (touchedIndex >= 0 &&
                            touchedIndex < sortedCategories.length) {
                          selectedCategory = sortedCategories[touchedIndex].key;
                          selectedCategoryPercentage = totalExpense > 0
                              ? (sortedCategories[touchedIndex].value /
                                      totalExpense) *
                                  100
                              : 0;
                        }
                      });
                    },
                  ),
                ),
              ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${selectedCategoryPercentage.toStringAsFixed(1)}%',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFFFFFFF),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    selectedCategory,
                    style: TextStyle(
                      fontSize: 14,
                      color: const Color(0xFFB9B9B9),
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<PieChartSectionData> _buildPieSections() {
    // Only show categories with transactions in the donut chart
    final sortedCategories = categoryTotals.entries
      .where((e) => e.value > 0)
      .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sortedCategories.asMap().entries.map((entry) {
      final index = entry.key;
      final category = entry.value;
      final isTouched = index == touchedIndex;
      
      return PieChartSectionData(
        color: Color(categoryColors[category.key] ?? 0xFFBBBBBB),
        value: category.value,
        title: '',
        radius: isTouched ? 28 : 24,
        borderSide: BorderSide.none,
      );
    }).toList();
  }

  Widget _buildCategoryLegend() {
    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF212121),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: sortedCategories.map((entry) {
          final total = selectedTab == 'income' ? totalIncome : totalExpense;
          final percentage = total > 0 ? (entry.value / total) * 100 : 0.0;
          final isSelected = entry.key == selectedCategory;
          final hasTransactions = entry.value > 0;
          
          return GestureDetector(
            onTap: () {
              setState(() {
                selectedCategory = entry.key;
                selectedCategoryPercentage = percentage;
              });
              if (hasTransactions) {
                _showCategoryTransactions(entry.key);
              }
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFAFCBEE).withOpacity(0.1) : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? const Color(0xFFAFCBEE) : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Color(categoryColors[entry.key] ?? 0xFFBBBBBB).withOpacity(hasTransactions ? 1.0 : 0.3),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.key,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                            color: hasTransactions ? const Color(0xFFFFFFFF) : const Color(0xFFB9B9B9),
                          ),
                        ),
                        Text(
                          hasTransactions ? 'Rp ${_formatNumber(entry.value)}' : 'Belum ada transaksi',
                          style: TextStyle(
                            fontSize: 12,
                            color: const Color(0xFFB9B9B9),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    hasTransactions ? '${percentage.toStringAsFixed(1)}%' : '0%',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                      color: hasTransactions ? const Color(0xFFFFFFFF) : const Color(0xFFB9B9B9),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.arrow_forward_ios, size: 14, color: const Color(0xFFB9B9B9)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _showCategoryTransactions(String categoryName) {
    final allTransactions = DatabaseService.getTransactions();
    final categoryId = categoryIds[categoryName];
    final targetType = selectedTab == 'income' ? 'income' : 'expense';
    
    final categoryTransactions = allTransactions.where((tx) {
      final txDate = DateTime.parse(tx['dateTime']);
      return tx['type'] == targetType && 
             tx['categoryId'] == categoryId &&
             txDate.isAfter(startDate.subtract(const Duration(days: 1))) && 
             txDate.isBefore(endDate.add(const Duration(days: 1)));
    }).toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0B0B0B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: Color(categoryColors[categoryName] ?? 0xFFBBBBBB),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      categoryName,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${categoryTransactions.length} transaksi',
                style: TextStyle(color: const Color(0xFFB9B9B9)),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  itemCount: categoryTransactions.length,
                  itemBuilder: (context, index) {
                    final tx = categoryTransactions[index];
                    final txDate = DateTime.parse(tx['dateTime']);
                    
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF212121),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tx['description'].isEmpty ? categoryName : tx['description'],
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  DateFormat('dd MMM yyyy, HH:mm').format(txDate),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: const Color(0xFFB9B9B9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            'Rp ${_formatNumber(tx['amount'])}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: selectedTab == 'income' ? const Color(0xFF19D600) : const Color(0xFFEF4444),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInsightCard() {
    final typeLabel = selectedTab == 'income' ? 'pemasukan' : 'pengeluaran';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF212121),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFAFCBEE).withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.lightbulb_outline, color: const Color(0xFFAFCBEE), size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '$selectedCategory jadi kategori $typeLabel terbesar, menyumbang ${selectedCategoryPercentage.toStringAsFixed(1)}% dari total $typeLabel di periode ini.',
              style: TextStyle(
                fontSize: 14,
                color: const Color(0xFFB9B9B9),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsGrid() {
    final allTransactions = DatabaseService.getTransactions();
    final transactions = allTransactions.where((tx) {
      final txDate = DateTime.parse(tx['dateTime']);
      return txDate.isAfter(startDate.subtract(const Duration(days: 1))) && 
             txDate.isBefore(endDate.add(const Duration(days: 1)));
    }).toList();
    
    final expenseTransactions = transactions.where((tx) => tx['type'] == 'expense').toList();
    final incomeTransactions = transactions.where((tx) => tx['type'] == 'income').toList();
    
    final daysDiff = endDate.difference(startDate).inDays + 1;
    final avgDailySpending = totalExpense / daysDiff;
    final avgDailyIncome = totalIncome / daysDiff;
    
    final highestTransaction = expenseTransactions.isEmpty
        ? 0.0
        : expenseTransactions
            .map((tx) => (tx['amount'] as num).toDouble())
            .reduce((a, b) => a > b ? a : b);

    final lowestTransaction = expenseTransactions.isEmpty
        ? 0.0
        : expenseTransactions
            .map((tx) => (tx['amount'] as num).toDouble())
            .reduce((a, b) => a < b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          // Poppins sets a taller line than the previous face, and these cards
          // carry an icon plus two lines of text; 1.5 left no room for it.
          childAspectRatio: 1.3,
          children: [
            _buildStatCard('Total Transaksi', totalTransactions.toString(), Icons.receipt_long),
            _buildStatCard('Total Pengeluaran', 'Rp ${_formatNumber(totalExpense)}', Icons.trending_down),
            _buildStatCard('Total Pemasukan', 'Rp ${_formatNumber(totalIncome)}', Icons.trending_up),
            _buildStatCard('Rata-rata Keluar/Hari', 'Rp ${_formatNumber(avgDailySpending)}', Icons.calendar_today),
            _buildStatCard('Rata-rata Masuk/Hari', 'Rp ${_formatNumber(avgDailyIncome)}', Icons.attach_money),
            _buildStatCard('Kategori Terbanyak', selectedCategory.isEmpty ? '—' : selectedCategory, Icons.star),
            _buildStatCard('Transaksi Tertinggi', 'Rp ${_formatNumber(highestTransaction)}', Icons.arrow_upward),
            _buildStatCard('Transaksi Terendah', 'Rp ${_formatNumber(lowestTransaction)}', Icons.arrow_downward),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF212121),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: const Color(0xFFAFCBEE), size: 20),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFFB9B9B9),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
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
