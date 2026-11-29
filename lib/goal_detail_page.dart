import 'package:flutter/material.dart';
import 'services/app_strings.dart';
import 'package:flutter/services.dart';
import 'services/app_strings.dart';
import 'package:intl/intl.dart';
import 'services/app_strings.dart';
import 'services/database_service.dart';
import 'services/app_strings.dart';
import 'add_goal_page.dart';
import 'services/app_strings.dart';

class GoalDetailPage extends StatefulWidget {
  final String goalId;

  const GoalDetailPage({super.key, required this.goalId});

  @override
  State<GoalDetailPage> createState() => _GoalDetailPageState();
}

class _GoalDetailPageState extends State<GoalDetailPage> {
  Map<String, dynamic>? goal;
  List<Map<String, dynamic>> wallets = [];
  List<Map<String, dynamic>> transactions = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      goal = DatabaseService.getGoal(widget.goalId);
      wallets = DatabaseService.getWallets();
      transactions = DatabaseService.getTransactions(goalId: widget.goalId);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (goal == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF0B0B0B),
        appBar: AppBar(title: const Text('Goal tidak ditemukan')),
        body: const Center(child: Text('Goal tidak ditemukan')),
      );
    }

    final currentAmount = goal!['currentAmount'];
    final targetAmount = goal!['targetAmount'];
    final progress = targetAmount > 0 
        ? (currentAmount / targetAmount * 100).clamp(0, 100) 
        : 0.0;
    final isCompleted = currentAmount >= targetAmount;

    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0B),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await Future.delayed(const Duration(milliseconds: 500));
                _loadData();
              },
              color: Color(goal!['color']),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                  _buildGoalInfo(progress, isCompleted),
                  const SizedBox(height: 24),
                  _buildQuickActions(),
                  const SizedBox(height: 24),
                  _buildProgressDetails(),
                  if (goal!['description'] != null && goal!['description'].isNotEmpty) ...[
                    const SizedBox(height: 24),
                    _buildDescription(),
                  ],
                  const SizedBox(height: 24),
                  _buildTransactionHistory(),
                  const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: Color(goal!['color']).withOpacity(0.2),
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8,
        bottom: 16,
        left: 16,
        right: 16,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back, color: Color(goal!['color'])),
            onPressed: () => Navigator.pop(context, true),
          ),
          Expanded(
            child: Text(
              goal!['name'],
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(goal!['color']),
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(Icons.refresh, color: Color(goal!['color'])),
                onPressed: _loadData,
                tooltip: 'Refresh',
              ),
              PopupMenuButton(
                icon: Icon(Icons.more_vert, color: Color(goal!['color'])),
                color: const Color(0xFF212121),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    child: Row(
                      children: [
                        Icon(Icons.edit, size: 20, color: Color(0xFFAFCBEE)),
                        SizedBox(width: 12),
                        Text(AppStrings.editGoal),
                      ],
                    ),
                    onTap: () async {
                      await Future.delayed(Duration.zero);
                      if (mounted) {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AddGoalPage(initialGoal: goal),
                          ),
                        );
                        if (result == true) _loadData();
                      }
                    },
                  ),
                  PopupMenuItem(
                    child: Row(
                      children: [
                        Icon(Icons.delete, size: 20, color: Color(0xFFEF4444)),
                        SizedBox(width: 12),
                        Text(AppStrings.deleteGoal),
                      ],
                    ),
                    onTap: () => _confirmDelete(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGoalInfo(double progress, bool isCompleted) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Color(goal!['color']).withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              IconData(goal!['icon'], fontFamily: 'MaterialIcons'),
              color: Color(goal!['color']),
              size: 48,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Rp ${_formatNumber(goal!['currentAmount'])}',
            style: const TextStyle(
              fontSize: 42,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFFFFFFF),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'dari Rp ${_formatNumber(goal!['targetAmount'])}',
            style: TextStyle(
              fontSize: 16,
              color: const Color(0xFFB9B9B9),
            ),
          ),
          const SizedBox(height: 24),
          
          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LinearProgressIndicator(
              value: progress / 100,
              backgroundColor: const Color(0xFF353535),
              valueColor: AlwaysStoppedAnimation<Color>(
                isCompleted ? const Color(0xFF19D600) : Color(goal!['color']),
              ),
              minHeight: 16,
            ),
          ),
          
          const SizedBox(height: 16),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${progress.toStringAsFixed(1)}% tercapai',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFFFFFFF),
                ),
              ),
              if (isCompleted)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF19D600),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '✓ Tercapai!',
                    style: TextStyle(
                      color: const Color(0xFFFFFFFF),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          Expanded(
            child: _buildActionButton(
              Icons.add_circle,
              AppStrings.addFunds,
              const Color(0xFF19D600),
              () => _showAddFundsDialog(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildActionButton(
              Icons.remove_circle,
              AppStrings.withdrawFunds,
              const Color(0xFFEF4444),
              () => _showWithdrawDialog(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF212121),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: const Color(0xFFB9B9B9),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressDetails() {
    final remaining = goal!['targetAmount'] - goal!['currentAmount'];
    final hasDeadline = goal!['deadline'] != null;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF212121),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Detail Target',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFFFFFFF),
            ),
          ),
          const SizedBox(height: 16),
          _buildDetailRow('Target', 'Rp ${_formatNumber(goal!['targetAmount'])}'),
          _buildDetailRow('Terkumpul', 'Rp ${_formatNumber(goal!['currentAmount'])}'),
          _buildDetailRow('Sisa', 'Rp ${_formatNumber(remaining > 0 ? remaining : 0)}'),
          if (hasDeadline) ...[
            const Divider(height: 24, color: const Color(0xFFB9B9B9)),
            _buildDetailRow(
              'Deadline',
              DateFormat('dd MMMM yyyy').format(DateTime.parse(goal!['deadline'])),
            ),
            _buildDetailRow(
              'Sisa Waktu',
              _getRemainingDays(DateTime.parse(goal!['deadline'])),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: const Color(0xFFB9B9B9),
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: const Color(0xFFFFFFFF),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDescription() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF212121),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Catatan',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFFFFFFF),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            goal!['description'],
            style: TextStyle(
              color: const Color(0xFFB9B9B9),
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  void _showAddFundsDialog() {
    final amountController = TextEditingController();
    String? selectedWalletId = wallets.isNotEmpty ? wallets[0]['id'] : null;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF212121),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: Text(AppStrings.addFunds),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Dari Wallet', style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF212121),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: DropdownButton<String>(
                    value: selectedWalletId,
                    isExpanded: true,
                    underline: const SizedBox(),
                    dropdownColor: const Color(0xFF212121),
                    items: wallets.map<DropdownMenuItem<String>>((wallet) {
                      return DropdownMenuItem<String>(
                        value: wallet['id'],
                        child: Row(
                          children: [
                            Icon(
                              IconData(wallet['icon'], fontFamily: 'MaterialIcons'),
                              color: Color(wallet['color']),
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Text(wallet['name']),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (value) => setDialogState(() => selectedWalletId = value),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Jumlah', style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14)),
                const SizedBox(height: 8),
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [_CurrencyInputFormatter()],
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    hintText: '0',
                    prefixText: 'Rp ',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                    filled: true,
                    fillColor: const Color(0xFF212121),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppStrings.cancel, style: TextStyle(color: const Color(0xFFB9B9B9))),
            ),
            TextButton(
              onPressed: () async {
                final amount = double.tryParse(
                  amountController.text.replaceAll('.', '').replaceAll(',', ''),
                );
                
                if (amount == null || amount <= 0) {
                  _showError('Jumlah tidak valid');
                  return;
                }
                
                if (selectedWalletId == null) {
                  _showError(AppStrings.selectWallet);
                  return;
                }
                
                // Check wallet balance
                final wallet = DatabaseService.getWallet(selectedWalletId!);
                if (wallet != null && wallet['balance'] < amount) {
                  _showError('Saldo wallet tidak cukup');
                  return;
                }
                
                // Create transaction record
                await DatabaseService.addTransaction({
                  'type': 'goal_deposit',
                  'walletId': selectedWalletId!,
                  'goalId': widget.goalId,
                  'categoryId': null,
                  'amount': amount,
                  'description': 'Transfer ke ${goal!['name']}',
                  'dateTime': DateTime.now().toIso8601String(),
                });
                
                Navigator.pop(context);
                _loadData();
                
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(AppStrings.fundsAdded),
                      backgroundColor: Color(0xFF19D600),
                    ),
                  );
                }
              },
              child: Text(AppStrings.add, style: TextStyle(color: Color(0xFFAFCBEE))),
            ),
          ],
        ),
      ),
    );
  }

  void _showWithdrawDialog() {
    final amountController = TextEditingController();
    String? selectedWalletId = wallets.isNotEmpty ? wallets[0]['id'] : null;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF212121),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: Text(AppStrings.withdrawFunds),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ke Wallet', style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF212121),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: DropdownButton<String>(
                    value: selectedWalletId,
                    isExpanded: true,
                    underline: const SizedBox(),
                    dropdownColor: const Color(0xFF212121),
                    items: wallets.map<DropdownMenuItem<String>>((wallet) {
                      return DropdownMenuItem<String>(
                        value: wallet['id'],
                        child: Row(
                          children: [
                            Icon(
                              IconData(wallet['icon'], fontFamily: 'MaterialIcons'),
                              color: Color(wallet['color']),
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Text(wallet['name']),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (value) => setDialogState(() => selectedWalletId = value),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Jumlah', style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14)),
                const SizedBox(height: 8),
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [_CurrencyInputFormatter()],
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    hintText: '0',
                    prefixText: 'Rp ',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                    filled: true,
                    fillColor: const Color(0xFF212121),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppStrings.cancel, style: TextStyle(color: const Color(0xFFB9B9B9))),
            ),
            TextButton(
              onPressed: () async {
                final amount = double.tryParse(
                  amountController.text.replaceAll('.', '').replaceAll(',', ''),
                );
                
                if (amount == null || amount <= 0) {
                  _showError('Jumlah tidak valid');
                  return;
                }
                
                if (selectedWalletId == null) {
                  _showError(AppStrings.selectWallet);
                  return;
                }
                
                // Check goal balance
                if (goal!['currentAmount'] < amount) {
                  _showError('Saldo goal tidak cukup');
                  return;
                }
                
                // Create transaction record
                await DatabaseService.addTransaction({
                  'type': 'goal_withdraw',
                  'walletId': selectedWalletId!,
                  'goalId': widget.goalId,
                  'categoryId': null,
                  'amount': amount,
                  'description': 'Tarik dari ${goal!['name']}',
                  'dateTime': DateTime.now().toIso8601String(),
                });
                
                Navigator.pop(context);
                _loadData();
                
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(AppStrings.fundsWithdrawn),
                      backgroundColor: Color(0xFF19D600),
                    ),
                  );
                }
              },
              child: const Text('Tarik', style: TextStyle(color: Color(0xFFAFCBEE))),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete() {
    Future.delayed(Duration.zero, () {
      // Check if goal has balance
      if (goal!['currentAmount'] > 0) {
        // Goal has balance, must withdraw first
        _showWithdrawBeforeDeleteDialog();
      } else {
        // Goal has no balance, safe to delete
        _showDeleteConfirmDialog();
      }
    });
  }

  void _showWithdrawBeforeDeleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF212121),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(AppStrings.cannotDelete),
        content: Text(
          'Target ini masih memiliki saldo Rp ${_formatNumber(goal!['currentAmount'])}\n\nTarik saldo terlebih dahulu sebelum menghapus target.',
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppStrings.cancel, style: TextStyle(color: const Color(0xFFB9B9B9))),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _showWithdrawDialog();
            },
            child: Text(AppStrings.withdrawBalance, style: TextStyle(color: Color(0xFFAFCBEE))),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF212121),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Hapus Target?'),
        content: const Text('Apakah kamu yakin ingin menghapus target ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppStrings.cancel, style: TextStyle(color: const Color(0xFFB9B9B9))),
          ),
          TextButton(
            onPressed: () async {
              await DatabaseService.deleteGoal(widget.goalId);
              Navigator.pop(context); // Close dialog
              Navigator.pop(context, true); // Close detail page
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(AppStrings.goalDeleted),
                  backgroundColor: Color(0xFF19D600),
                ),
              );
            },
            child: Text(AppStrings.delete, style: TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      ),
    );
  }

  String _getRemainingDays(DateTime deadline) {
    final now = DateTime.now();
    final difference = deadline.difference(now).inDays;
    
    if (difference < 0) {
      return 'Melewati deadline';
    } else if (difference == 0) {
      return 'Hari ini!';
    } else if (difference == 1) {
      return '1 hari lagi';
    } else {
      return '$difference hari lagi';
    }
  }

  Widget _buildTransactionHistory() {
    if (transactions.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: const Color(0xFF212121),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(Icons.history, size: 48, color: const Color(0xFF797979)),
            const SizedBox(height: 12),
            Text(
              AppStrings.noHistoryYet,
              style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF212121),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.transactionHistory,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFFFFFFF),
            ),
          ),
          const SizedBox(height: 16),
          ...transactions.map((tx) => _buildTransactionItem(tx)).toList(),
        ],
      ),
    );
  }

  Widget _buildTransactionItem(Map<String, dynamic> tx) {
    final isDeposit = tx['type'] == 'goal_deposit';
    final wallet = DatabaseService.getWallets().firstWhere(
      (w) => w['id'] == tx['walletId'],
      orElse: () => {'name': 'Unknown', 'icon': Icons.wallet.codePoint, 'color': 0xFFFFFFFF},
    );
    final date = DateTime.parse(tx['dateTime']);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF212121),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (isDeposit ? const Color(0xFF19D600) : const Color(0xFFEF4444)).withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isDeposit ? Icons.arrow_downward : Icons.arrow_upward,
              color: isDeposit ? const Color(0xFF19D600) : const Color(0xFFEF4444),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isDeposit ? 'Dari ${wallet['name']}' : 'Ke ${wallet['name']}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: const Color(0xFFFFFFFF),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    color: const Color(0xFFB9B9B9),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${isDeposit ? '+' : '-'}Rp ${_formatNumber(tx['amount'])}',
            style: TextStyle(
              color: isDeposit ? const Color(0xFF19D600) : const Color(0xFFEF4444),
              fontWeight: FontWeight.bold,
              fontSize: 14,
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

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFEF4444),
      ),
    );
  }
}

class _CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) return newValue.copyWith(text: '');
    String digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return newValue.copyWith(text: '');
    final formatter = NumberFormat('#,###', 'id_ID');
    String formatted = formatter.format(int.parse(digitsOnly)).replaceAll(',', '.');
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
