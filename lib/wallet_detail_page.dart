import 'package:flutter/material.dart';
import 'services/app_strings.dart';
import 'add_transaction_page.dart';
import 'services/app_strings.dart';
import 'services/database_service.dart';
import 'services/app_strings.dart';
import 'edit_wallet_page.dart';
import 'services/app_strings.dart';

class WalletDetailPage extends StatefulWidget {
  final String walletName;
  final double balance;
  final Color walletColor;
  final IconData walletIcon;
  final String walletId;

  const WalletDetailPage({
    super.key,
    required this.walletId,
    required this.walletName,
    required this.balance,
    required this.walletColor,
    required this.walletIcon,
  });

  @override
  State<WalletDetailPage> createState() => _WalletDetailPageState();
}

class _WalletDetailPageState extends State<WalletDetailPage> {
  String selectedFilter = 'Semua';
  double currentBalance = 0;
  Color currentColor = const Color(0xFF55BEFF);
  IconData currentIcon = Icons.wallet;
  String currentName = '';
  String walletId = '';
  List<Map<String, dynamic>> transactions = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      final wallets = DatabaseService.getWallets();
      Map<String, dynamic> wallet;
      if (widget.walletId.isNotEmpty) {
        final found = wallets.firstWhere(
          (w) => w['id'] == widget.walletId,
          orElse: () => <String, dynamic>{},
        );
        if (found.isNotEmpty) {
          wallet = found;
        } else {
          // Fallback to name lookup
          wallet = wallets.firstWhere(
            (w) => w['name'] == widget.walletName,
            orElse: () => {
              'balance': widget.balance, 'id': '',
              'color': widget.walletColor.value,
              'icon': widget.walletIcon.codePoint,
              'name': widget.walletName,
            },
          );
        }
      } else {
        wallet = wallets.firstWhere(
          (w) => w['name'] == widget.walletName,
          orElse: () => {
            'balance': widget.balance, 'id': '',
            'color': widget.walletColor.value,
            'icon': widget.walletIcon.codePoint,
            'name': widget.walletName,
          },
        );
      }

      walletId = wallet['id'];
      currentBalance = wallet['balance'];
      currentColor = Color(wallet['color']);
      currentIcon = IconData(wallet['icon'], fontFamily: 'MaterialIcons');
      currentName = wallet['name'];

      // Get transactions for this wallet
      transactions = DatabaseService.getTransactions(walletId: walletId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0B),
      body: Column(
        children: [
          // Colored Header
          _buildHeader(),
          
          // Wallet Info
          _buildWalletInfo(),
          
          // Quick Actions
          _buildQuickActions(),
          
          const SizedBox(height: 24),
          
          // Filters
          _buildFilters(),
          
          const SizedBox(height: 16),
          
          // Transaction Timeline
          Expanded(child: _buildTransactionList()),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: currentColor.withOpacity(0.3),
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
            icon: Icon(Icons.arrow_back, color: currentColor),
            onPressed: () => Navigator.pop(context),
          ),
          // A long wallet name used to push the settings button off the edge.
          Expanded(
            child: Text(
              currentName,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: currentColor,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.settings_outlined, color: currentColor),
            onPressed: () async {
              if (walletId.isNotEmpty) {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EditWalletPage(
                      walletId: walletId,
                      currentName: currentName,
                      currentBalance: currentBalance,
                      currentIcon: currentIcon.codePoint,
                      currentColor: currentColor.value,
                    ),
                  ),
                );
                
                if (result == true) {
                  _loadData();
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildWalletInfo() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: currentColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(currentIcon, color: currentColor, size: 40),
          ),
          const SizedBox(height: 16),
          Text(
            'Rp ${_formatNumber(currentBalance)}',
            style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFFFFFFF),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _getWalletType(),
            style: TextStyle(
              fontSize: 16,
              color: const Color(0xFFB9B9B9),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildActionButton(Icons.add_circle, 'Pemasukan', const Color(0xFF19D600)),
          _buildActionButton(Icons.remove_circle, 'Pengeluaran', const Color(0xFFEF4444)),
          _buildActionButton(Icons.swap_horiz, 'Transfer', const Color(0xFFAFCBEE)),
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label, Color color) {
    return GestureDetector(
      onTap: () async {
        String type = 'expense';
        if (label == 'Pemasukan') type = 'income';
        if (label == 'Transfer') type = 'transfer';
        
        // Get wallet ID
        final wallets = DatabaseService.getWallets();
        final wallet = wallets.firstWhere(
          (w) => w['name'] == widget.walletName,
          orElse: () => {},
        );
        
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AddTransactionPage(
              initialType: type,
              initialWalletId: wallet.isNotEmpty ? wallet['id'] : null,
            ),
          ),
        );
        
        if (result == true) {
          _loadData(); // Refresh data
        }
      },
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF212121),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          // "Pengeluaran" is the widest of the three and each column only owns
          // a third of the row, so it scales down rather than overflowing.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFFB9B9B9),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    // Three chips with Indonesian labels do not fit across a 360dp screen at
    // this padding, so the row scrolls rather than overflowing.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _buildFilterChip('Semua'),
          const SizedBox(width: 8),
          _buildFilterChip('Pemasukan'),
          const SizedBox(width: 8),
          _buildFilterChip('Pengeluaran'),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = selectedFilter == label;
    return GestureDetector(
      onTap: () => setState(() => selectedFilter = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFAFCBEE).withOpacity(0.2) : Colors.transparent,
          border: Border.all(
            color: isSelected ? const Color(0xFFAFCBEE) : const Color(0xFF353535),
            width: 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? const Color(0xFFAFCBEE) : const Color(0xFFB9B9B9),
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionList() {
    final grouped = _getGroupedTransactions();
    
    if (transactions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined, size: 64, color: const Color(0xFF797979)),
            const SizedBox(height: 16),
            Text(AppStrings.noTransactionsYet, style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 16)),
          ],
        ),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: grouped.length,
      itemBuilder: (context, index) {
        final entry = grouped[index];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDateHeader(entry['date'], entry['dailyTotal']),
            ...entry['transactions'].map((t) => _buildTransactionItem(t)).toList(),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  Widget _buildDateHeader(String date, double dailyTotal) {
    final color = dailyTotal >= 0 ? const Color(0xFF19D600) : const Color(0xFFEF4444);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            date,
            style: TextStyle(
              color: const Color(0xFFB9B9B9),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            '${dailyTotal >= 0 ? '+' : ''}Rp ${_formatNumber(dailyTotal.abs())}',
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionItem(Map<String, dynamic> t) {
    // Determine if this is income or expense for THIS wallet
    bool isPositive = false;
    String displaySign = '-';
    Color displayColor = const Color(0xFFEF4444);
    
    // Get wallet ID for comparison
    final wallets = DatabaseService.getWallets();
    final currentWallet = wallets.firstWhere(
      (w) => w['name'] == widget.walletName,
      orElse: () => {},
    );
    final currentWalletId = currentWallet.isNotEmpty ? currentWallet['id'] : '';
    
    if (t['type'] == 'income') {
      isPositive = true;
      displaySign = '+';
      displayColor = const Color(0xFF19D600);
    } else if (t['type'] == 'expense') {
      isPositive = false;
      displaySign = '-';
      displayColor = const Color(0xFFEF4444);
    } else if (t['type'] == 'transfer') {
      // Check if this wallet is the source or destination
      if (t['walletId'] == currentWalletId) {
        // This is the source wallet - money going out
        isPositive = false;
        displaySign = '-';
        displayColor = const Color(0xFFEF4444);
      } else if (t['destinationWalletId'] == currentWalletId) {
        // This is the destination wallet - money coming in
        isPositive = true;
        displaySign = '+';
        displayColor = const Color(0xFF19D600);
      }
    } else if (t['type'] == 'goal_deposit') {
      // Money going to goal from this wallet
      isPositive = false;
      displaySign = '-';
      displayColor = const Color(0xFFEF4444);
    } else if (t['type'] == 'goal_withdraw') {
      // Money coming from goal to this wallet
      isPositive = true;
      displaySign = '+';
      displayColor = const Color(0xFF19D600);
    }
    
    // Get category info or goal info
    String categoryName = 'Target';
    int categoryIcon = Icons.savings.codePoint;
    int categoryColor = 0xFFAFCBEE;
    
    if (t['type'] == 'goal_deposit' || t['type'] == 'goal_withdraw') {
      // This is a goal transaction
      final goal = DatabaseService.getGoal(t['goalId']);
      if (goal != null) {
        categoryName = goal['name'];
        categoryIcon = goal['icon'];
        categoryColor = goal['color'];
      }
    } else {
      // Regular transaction with category
      final category = DatabaseService.getCategories().firstWhere(
        (cat) => cat['id'] == t['categoryId'],
        orElse: () => {'name': 'Unknown', 'icon': Icons.help.codePoint, 'color': 0xFFFFFFFF},
      );
      categoryName = category['name'];
      categoryIcon = category['icon'];
      categoryColor = category['color'];
    }
    
    // Get wallet name to display
    String walletDisplayName = widget.walletName;
    String description = t['description'] ?? '';
    
    if (t['type'] == 'transfer') {
      if (t['walletId'] == currentWalletId) {
        // Source wallet - show destination
        final destWallet = wallets.firstWhere(
          (w) => w['id'] == t['destinationWalletId'],
          orElse: () => {'name': 'Unknown'},
        );
        walletDisplayName = 'Ke ${destWallet['name']}';
      } else {
        // Destination wallet - show source
        final sourceWallet = wallets.firstWhere(
          (w) => w['id'] == t['walletId'],
          orElse: () => {'name': 'Unknown'},
        );
        walletDisplayName = 'Dari ${sourceWallet['name']}';
      }
    } else if (t['type'] == 'goal_deposit') {
      walletDisplayName = 'Transfer ke Goal';
    } else if (t['type'] == 'goal_withdraw') {
      walletDisplayName = 'Dari Goal';
    }
    
    return GestureDetector(
      onTap: () => _showTransactionDetail(t),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Color(categoryColor).withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                IconData(categoryIcon, fontFamily: 'MaterialIcons'),
                color: Color(categoryColor),
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    description.isEmpty ? categoryName : description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: Color(0xFFFFFFFF),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$categoryName • $walletDisplayName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFB9B9B9),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // An amount has no length limit, and this row also carries an icon
            // and two lines of label. Capping the amount and scaling it down
            // keeps the row inside the screen instead of overflowing it.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 132),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  '${displaySign}Rp ${_formatNumber(t['amount'])}',
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    color: displayColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTransactionDetail(Map<String, dynamic> transaction) {
    final isGoalTx = transaction['type'] == 'goal_deposit' || transaction['type'] == 'goal_withdraw';
    final isGoalDeposit = transaction['type'] == 'goal_deposit';

    Map<String, dynamic> category;
    if (isGoalTx) {
      final goal = DatabaseService.getGoal(transaction['goalId']);
      category = goal != null
          ? {'name': goal['name'], 'icon': goal['icon'], 'color': goal['color']}
          : {'name': 'Target', 'icon': Icons.savings.codePoint, 'color': 0xFFAFCBEE};
    } else {
      category = DatabaseService.getCategories().firstWhere(
        (cat) => cat['id'] == transaction['categoryId'],
        orElse: () => {'name': 'Unknown', 'icon': Icons.help.codePoint, 'color': 0xFFFFFFFF},
      );
    }
    
    final wallet = DatabaseService.getWallets().firstWhere(
      (w) => w['id'] == transaction['walletId'],
      orElse: () => {'name': 'Unknown'},
    );
    
    final dateTime = DateTime.parse(transaction['dateTime']);
    final typeLabel = isGoalDeposit
        ? AppStrings.addFunds
        : transaction['type'] == 'goal_withdraw'
            ? AppStrings.withdrawFunds
            : transaction['type'] == 'income'
                ? AppStrings.incomeLabel
                : transaction['type'] == 'expense'
                    ? AppStrings.expenseLabel
                    : AppStrings.transfer;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF212121),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(AppStrings.transactionDetails),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow(AppStrings.type, typeLabel),
            _buildDetailRow('Jumlah', 'Rp ${_formatNumber(transaction['amount'])}'),
            _buildDetailRow(AppStrings.category, category['name']),
            _buildDetailRow('Wallet', wallet['name']),
            _buildDetailRow('Deskripsi', (transaction['description'] ?? '').isEmpty ? '-' : transaction['description']),
            _buildDetailRow(AppStrings.date, '${dateTime.day}/${dateTime.month}/${dateTime.year}'),
            _buildDetailRow(AppStrings.time, '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppStrings.close, style: TextStyle(color: const Color(0xFFB9B9B9))),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _confirmDeleteTransaction(transaction);
            },
            child: Text(AppStrings.delete, style: TextStyle(color: Color(0xFFEF4444))),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddTransactionPage(
                    initialTransaction: transaction,
                  ),
                ),
              );
              if (result == true) {
                _loadData();
              }
            },
            child: const Text('Ubah', style: TextStyle(color: Color(0xFFAFCBEE))),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14),
            ),
          ),
          const Text(': ', style: TextStyle(color: const Color(0xFFB9B9B9))),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: const Color(0xFFFFFFFF), fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteTransaction(Map<String, dynamic> transaction) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF212121),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(AppStrings.deleteTransaction),
        content: const Text('Apakah kamu yakin ingin menghapus transaksi ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppStrings.cancel, style: TextStyle(color: const Color(0xFFB9B9B9))),
          ),
          TextButton(
            onPressed: () async {
              await DatabaseService.deleteTransaction(transaction['id']);
              Navigator.pop(context);
              _loadData();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(AppStrings.transactionDeleted),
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

  List<Map<String, dynamic>> _getGroupedTransactions() {
    // Get current wallet ID
    final wallets = DatabaseService.getWallets();
    final currentWallet = wallets.firstWhere(
      (w) => w['name'] == widget.walletName,
      orElse: () => {},
    );
    final currentWalletId = currentWallet.isNotEmpty ? currentWallet['id'] : '';
    
    var filtered = transactions.where((t) {
      if (selectedFilter == 'Semua') return true;
      
      // For filter purposes, check if transaction is income or expense FOR THIS WALLET
      if (selectedFilter == 'Pemasukan') {
        if (t['type'] == 'income') return true;
        if (t['type'] == 'transfer' && t['destinationWalletId'] == currentWalletId) return true;
        return false;
      }
      
      if (selectedFilter == 'Pengeluaran') {
        if (t['type'] == 'expense') return true;
        if (t['type'] == 'transfer' && t['walletId'] == currentWalletId) return true;
        return false;
      }
      
      return false;
    }).toList();

    Map<String, List<Map<String, dynamic>>> grouped = {};
    for (var t in filtered) {
      final dateKey = _formatDate(DateTime.parse(t['dateTime']));
      grouped[dateKey] = grouped[dateKey] ?? [];
      grouped[dateKey]!.add(t);
    }

    return grouped.entries.map((e) {
      double dailyTotal = 0;
      for (var t in e.value) {
        if (t['type'] == 'income') {
          dailyTotal += t['amount'];
        } else if (t['type'] == 'expense') {
          dailyTotal -= t['amount'];
        } else if (t['type'] == 'transfer') {
          // Check if source or destination for THIS wallet
          if (t['walletId'] == currentWalletId) {
            // Money going out
            dailyTotal -= t['amount'];
          } else if (t['destinationWalletId'] == currentWalletId) {
            // Money coming in
            dailyTotal += t['amount'];
          }
        }
      }
      return {'date': e.key, 'transactions': e.value, 'dailyTotal': dailyTotal};
    }).toList();
  }

  String _formatDate(DateTime date) {
    final days = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Ags', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${days[date.weekday % 7]}, ${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _getWalletType() {
    if (widget.walletName.contains('Bank') || widget.walletName.contains('BCA')) {
      return 'Rekening Bank';
    } else if (widget.walletName.contains('E-Wallet')) {
      return 'Dompet Digital';
    } else if (widget.walletName.contains('Emergency')) {
      return 'Dana Darurat';
    }
    return 'Uang Tunai';
  }

  String _formatNumber(double number) {
    return number.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }
}

