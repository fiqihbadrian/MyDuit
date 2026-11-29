import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'wallet_page.dart';
import 'analytics_page.dart';
import 'more_page.dart';
import 'goals_page.dart';
import 'weekly_page.dart';
import 'add_transaction_page.dart';
import 'services/database_service.dart';
import 'services/language_service.dart';
import 'services/app_strings.dart';
import 'services/notification_service.dart';
import 'services/weekly_cycle.dart';
import 'notif_pending_page.dart';
import 'widgets/custom_bottom_navbar.dart';
import 'pin_lock_screen.dart';
import 'theme/sanity_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseService.init();
  await LanguageService.init();
  runApp(const MyUangApp());
}

class MyUangApp extends StatelessWidget {
  const MyUangApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyUang',
      debugShowCheckedModeBanner: false,
      theme: SanityTheme.dark(),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  bool _isUnlocked = false;
  bool _isCheckingPin = true;
  int _refreshToken = 0;
  StreamSubscription<NotifSyncResult>? _shareSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.listen();
    _shareSub = NotificationService.onShare.listen(_onShared);
    _checkPinLock();
  }

  @override
  void dispose() {
    _shareSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isUnlocked) {
      _syncNotifications();
    }
  }

  /// Wallets may have been re-linked elsewhere, so push the config first, then
  /// pick up whatever the listener captured while the app was away.
  Future<void> _syncNotifications() async {
    await NotificationService.syncConfig();
    final result = await NotificationService.sync();
    if (!mounted || result.isEmpty) return;

    setState(() => _refreshToken++);

    // A share that launched the app is drained here rather than announced on
    // the channel, so this is the only place its result is ever seen.
    if (result.shared != null) {
      await _showShareResult(result);
      return;
    }

    final message = result.recordedCount > 0
        ? '${result.recordedCount} transaksi tercatat dari notifikasi'
        : '${result.pendingCount} notifikasi perlu dilengkapi nominalnya';
    final color = result.recordedCount > 0
        ? const Color(0xFF19D600)
        : const Color(0xFFF59E0B);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  Future<void> _onShared(NotifSyncResult result) async {
    if (!mounted) return;
    setState(() => _refreshToken++);

    // The sheet shows the amount and the wallet. Neither belongs on a locked
    // screen, and the record itself is already made either way.
    if (!_isUnlocked) return;
    await _showShareResult(result);
  }

  /// Confirms what a shared receipt turned into.
  ///
  /// An automatic capture can fail quietly — the user never asked for it. A
  /// share cannot: they tapped Bagikan, they are looking at the screen, and
  /// silence reads as a broken feature.
  Future<void> _showShareResult(NotifSyncResult result) {
    final event = result.shared;
    if (event == null) return Future.value();

    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => ShareResultSheet(
        event: event,
        recorded: result.recorded.any((item) => item.id == event.id),
        waiting: result.pendingCount,
        onOpenPending: () {
          Navigator.pop(sheetContext);
          _openPending();
        },
      ),
    );
  }

  Future<void> _openPending() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NotifPendingPage()),
    );
    if (mounted) setState(() => _refreshToken++);
  }

  Future<void> _checkPinLock() async {
    final prefs = await SharedPreferences.getInstance();
    final isPinEnabled = prefs.getBool('pin_enabled') ?? false;

    if (isPinEnabled) {
      // Show PIN lock screen
      if (mounted) {
        final unlocked = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (context) => const PinLockScreen(),
            fullscreenDialog: true,
          ),
        );
        
        if (unlocked == true) {
          setState(() {
            _isUnlocked = true;
            _isCheckingPin = false;
          });
          _syncNotifications();
        } else {
          // PIN not verified, close app
          setState(() => _isCheckingPin = false);
        }
      }
    } else {
      // PIN not enabled, proceed
      setState(() {
        _isUnlocked = true;
        _isCheckingPin = false;
      });
      _syncNotifications();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingPin) {
      return const Scaffold(
        backgroundColor: Color(0xFF0B0B0B),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFAFCBEE)),
        ),
      );
    }

    if (!_isUnlocked) {
      return const Scaffold(
        backgroundColor: Color(0xFF0B0B0B),
        body: Center(
          child: Text(
            'Aplikasi terkunci',
            style: TextStyle(color: const Color(0xFFFFFFFF)),
          ),
        ),
      );
    }

    Widget currentPage;
    switch (_currentIndex) {
      case 0:
        currentPage = HomePage(refreshToken: _refreshToken);
        break;
      case 1:
        currentPage = const WeeklyPage();
        break;
      case 2:
        currentPage = const AnalyticsPage();
        break;
      case 3:
        currentPage = const WalletPage();
        break;
      case 4:
        currentPage = const GoalsPage();
        break;
      case 5:
        currentPage = const MorePage();
        break;
      default:
        currentPage = const Center(child: Text('Coming Soon'));
    }
    
    return Scaffold(
      body: currentPage,
      extendBody: true,
      resizeToAvoidBottomInset: false,
      bottomNavigationBar: SafeArea(
        child: CustomBottomNavBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  final int refreshToken;

  const HomePage({super.key, this.refreshToken = 0});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  double totalBalance = 0;
  double income = 0;
  double expense = 0;
  WeeklyStat? _week;
  String selectedFilter = 'all'; // Use lowercase keys: 'all', 'income', 'expense'
  List<Map<String, dynamic>> transactions = [];
  bool isSearching = false;
  bool _hideBalance = false;
  int pendingCount = 0;
  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) _loadData();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _loadData() {
    setState(() {
      totalBalance = DatabaseService.getTotalBalance();
      income = DatabaseService.getMonthlyIncome();
      expense = DatabaseService.getMonthlyExpense();
      // Monthly totals are kept for the all-time balance card's context, but
      // the live figure on screen is the week: that is the cycle the money
      // actually arrives on, and a monthly number four weeks out of date tells
      // the user nothing about whether they can afford something today.
      _week = WeeklyCycle.stat(WeeklyCycle.startOfWeek(DateTime.now()));
      transactions = DatabaseService.getTransactions();
      pendingCount = NotificationService.pendingCount();
    });
  }

  List<Map<String, dynamic>> get filteredTransactions {
    var filtered = transactions;
    
    // Filter by type
    if (selectedFilter == 'income') {
      filtered = filtered.where((tx) => tx['type'] == 'income').toList();
    } else if (selectedFilter == 'expense') {
      filtered = filtered.where((tx) => tx['type'] == 'expense').toList();
    }
    
    // Filter by search query
    if (searchController.text.isNotEmpty) {
      final query = searchController.text.toLowerCase();
      filtered = filtered.where((tx) {
        final description = (tx['description'] ?? '').toLowerCase();
        final category = DatabaseService.getCategories()
            .firstWhere((cat) => cat['id'] == tx['categoryId'], 
                orElse: () => {'name': ''})['name']
            .toLowerCase();
        return description.contains(query) || category.contains(query);
      }).toList();
    }
    
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final netIncome = income - expense;
    // Prefer the week. Falling back to the monthly figures only when the
    // weekly stat has not loaded yet keeps the card from flashing zeros.
    final w = _week;
    final weekIncome = w?.income ?? income;
    final weekExpense = w?.expense ?? expense;
    final weekNet = w?.net ?? netIncome;
    final safeToSpend = w?.freeToSpend ?? weekNet;
    
    return Scaffold(
      appBar: AppBar(
        title: isSearching
            ? TextField(
                controller: searchController,
                autofocus: true,
                style: const TextStyle(color: const Color(0xFFFFFFFF)),
                decoration: InputDecoration(
                  hintText: AppStrings.searchTransactions,
                  hintStyle: TextStyle(color: const Color(0xFFB9B9B9)),
                  border: InputBorder.none,
                ),
                onChanged: (value) => setState(() {}),
              )
            : const Text('MyUang', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                isSearching = !isSearching;
                if (!isSearching) {
                  searchController.clear();
                }
              });
            },
          ),
          IconButton(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_outlined),
                if (pendingCount > 0)
                  Positioned(
                    right: -1,
                    top: -1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFAFCBEE),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const NotifPendingPage()),
              );
              _loadData();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Balance Card
          GestureDetector(
            onTap: () {
              // Navigate to Wallet tab (index 2)
              final mainScreenState = context.findAncestorStateOfType<_MainScreenState>();
              if (mainScreenState != null) {
                mainScreenState.setState(() {
                  mainScreenState._currentIndex = 2;
                });
              }
            },
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF212121),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.totalBalance,
                        style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14),
                      ),
                      IconButton(
                        icon: Icon(
                          _hideBalance ? Icons.visibility_off : Icons.visibility,
                          color: const Color(0xFFB9B9B9),
                          size: 20,
                        ),
                        onPressed: () {
                          setState(() {
                            _hideBalance = !_hideBalance;
                          });
                        },
                      ),
                    ],
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _hideBalance ? 'Rp ******' : 'Rp ${_formatNumber(totalBalance)}',
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFFFFFFF),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Balance above is all-time; these three reset every week.
                  // Watching a figure that only resets once a month while the
                  // money arrives once a week means most of the month is spent
                  // on a number that no longer describes anything.
                  Text(
                    AppStrings.thisWeek,
                    style: const TextStyle(color: Color(0xFFB9B9B9), fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _buildSummaryItem(AppStrings.income, weekIncome, const Color(0xFF19D600), _hideBalance)),
                      Expanded(child: _buildSummaryItem(AppStrings.expense, weekExpense, const Color(0xFFEF4444), _hideBalance)),
                      Expanded(child: _buildSummaryItem(AppStrings.net, weekNet, const Color(0xFFAFCBEE), _hideBalance)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // The honest number: what is actually left to use, not what
                  // came in. Shown last and set apart, because it is the one
                  // number that decides whether the casing gets bought.
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0B0B0B),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: safeToSpend >= 0
                            ? const Color(0xFF19D600).withOpacity(0.35)
                            : const Color(0xFFEF4444).withOpacity(0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          safeToSpend >= 0
                              ? Icons.savings_outlined
                              : Icons.warning_amber_rounded,
                          size: 18,
                          color: safeToSpend >= 0
                              ? const Color(0xFF19D600)
                              : const Color(0xFFEF4444),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Aman dipakai minggu ini',
                                style: TextStyle(
                                  color: Color(0xFFB9B9B9),
                                  fontSize: 11.5,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                _hideBalance
                                    ? 'Rp ***'
                                    : 'Rp ${_formatNumber(safeToSpend.abs())}',
                                style: TextStyle(
                                  color: safeToSpend >= 0
                                      ? const Color(0xFFFFFFFF)
                                      : const Color(0xFFEF4444),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (w != null && w.saved > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF19D600).withOpacity(0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _hideBalance
                                  ? 'disisihkan'
                                  : 'disisihkan Rp ${_formatNumber(w.saved)}',
                              style: const TextStyle(
                                color: Color(0xFF19D600),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        if (w != null && w.saved == 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'belum nabung',
                              style: TextStyle(
                                color: Color(0xFFEF4444),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 8),
          
          // Filters
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('all', AppStrings.all),
                        const SizedBox(width: 8),
                        _buildFilterChip('income', AppStrings.income),
                        const SizedBox(width: 8),
                        _buildFilterChip('expense', AppStrings.expense),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const AddTransactionPage()),
                    );
                    if (result == true) {
                      _loadData();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFAFCBEE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.add, color: const Color(0xFF0B0B0B), size: 18),
                        SizedBox(width: 4),
                        Text(
                          'Tambah',
                          style: TextStyle(
                            color: const Color(0xFF0B0B0B),
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Transaction List
          Expanded(
            child: filteredTransactions.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.receipt_long_outlined, size: 64, color: const Color(0xFF797979)),
                        const SizedBox(height: 16),
                        Text(AppStrings.noTransactions, style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 16)),
                        const SizedBox(height: 8),
                        Text(AppStrings.tapPlusToAdd, style: TextStyle(color: const Color(0xFF797979), fontSize: 14)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(left: 16, right: 16, bottom: 100),
                    itemCount: _getGroupedTransactions().length,
                    itemBuilder: (context, index) {
                      final group = _getGroupedTransactions()[index];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDateHeader(group['date']),
                          ...group['transactions'].map((t) => _buildTransactionItemFromDb(t)).toList(),
                          const SizedBox(height: 16),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, double amount, Color color, bool hide) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Color(0xFFB9B9B9), fontSize: 12),
        ),
        const SizedBox(height: 4),
        // Figures grow without limit — "Rp 1.500.000" is ten times the width of
        // "Rp 15.000" — and each column only owns a third of the row. Scaling
        // down keeps the amount on one line; wrapping it would push the digits
        // under the label and read as two separate numbers.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            hide ? 'Rp ***' : 'Rp ${_formatNumber(amount)}',
            maxLines: 1,
            softWrap: false,
            style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  String _formatNumber(double number) {
    return number.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }

  List<Map<String, dynamic>> _getGroupedTransactions() {
    Map<String, List<Map<String, dynamic>>> grouped = {};
    for (var t in filteredTransactions) {
      final dateKey = _formatDate(DateTime.parse(t['dateTime']));
      grouped[dateKey] = grouped[dateKey] ?? [];
      grouped[dateKey]!.add(t);
    }

    return grouped.entries.map((e) {
      return {'date': e.key, 'transactions': e.value};
    }).toList();
  }

  Widget _buildDateHeader(String date) {
    // Calculate total for this date
    final dateTransactions = filteredTransactions.where((tx) {
      final txDate = DateTime.parse(tx['dateTime']);
      return _formatDate(txDate) == date;
    }).toList();
    
    double dayTotal = 0;
    for (var tx in dateTransactions) {
      if (tx['type'] == 'income') {
        dayTotal += tx['amount'];
      } else if (tx['type'] == 'expense') {
        dayTotal -= tx['amount'];
      }
    }
    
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
            'Rp ${_formatNumber(dayTotal.abs())}',
            style: TextStyle(
              color: dayTotal >= 0 ? const Color(0xFF19D600) : const Color(0xFFEF4444),
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${AppStrings.getDayName(date.weekday)}, ${date.day} ${AppStrings.getMonthName(date.month)} ${date.year}';
  }
  
  Widget _buildTransactionItemFromDb(Map<String, dynamic> tx) {
    final isIncome = tx['type'] == 'income';
    // Goal transactions carry a goalId (not a categoryId) - resolve the goal
    // so they show the goal name/icon instead of "Unknown".
    final isGoalDeposit = tx['type'] == 'goal_deposit';
    final isGoalWithdraw = tx['type'] == 'goal_withdraw';

    Map<String, dynamic> category;
    if (isGoalDeposit || isGoalWithdraw) {
      final goal = DatabaseService.getGoal(tx['goalId']);
      category = goal != null
          ? {'name': goal['name'], 'icon': goal['icon'], 'color': goal['color']}
          : {'name': 'Target', 'icon': Icons.savings.codePoint, 'color': 0xFFAFCBEE};
    } else {
      category = DatabaseService.getCategories().firstWhere(
        (cat) => cat['id'] == tx['categoryId'],
        orElse: () => {'name': 'Unknown', 'icon': Icons.help.codePoint, 'color': 0xFFFFFFFF},
      );
    }

    // Determine sign/color for this wallet view
    final bool isPositive;
    if (isIncome) {
      isPositive = true;
    } else if (isGoalDeposit) {
      isPositive = false;
    } else if (isGoalWithdraw) {
      isPositive = true;
    } else {
      isPositive = false;
    }

    return GestureDetector(
      onTap: () => _showTransactionDetailDialog(tx),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF212121),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Color(category['color']).withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                IconData(category['icon'], fontFamily: 'MaterialIcons'),
                color: Color(category['color']),
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (tx['description'] ?? '').isEmpty ? category['name'] : tx['description'],
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    category['name'],
                    style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 12),
                  ),
                ],
              ),
            ),
            Text(
              '${isPositive ? '+' : '-'} Rp ${_formatNumber(tx['amount'])}',
              style: TextStyle(
                color: isPositive ? const Color(0xFF19D600) : const Color(0xFFEF4444),
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildFilterChip(String key, String label) {
    final isSelected = selectedFilter == key;
    return GestureDetector(
      onTap: () => setState(() => selectedFilter = key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFAFCBEE) : const Color(0xFF212121),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? const Color(0xFF0B0B0B) : const Color(0xFFB9B9B9),
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  void _showTransactionDetailDialog(Map<String, dynamic> transaction) {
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
    final txDate = DateTime.parse(transaction['dateTime']);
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
      builder: (context) => Dialog(
        backgroundColor: const Color(0xFF212121),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Color(category['color']).withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      IconData(category['icon'], fontFamily: 'MaterialIcons'),
                      color: Color(category['color']),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (transaction['description'] ?? '').isEmpty ? category['name'] : transaction['description'],
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          typeLabel,
                          style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _buildDetailRow(AppStrings.amount, 'Rp ${_formatNumber(transaction['amount'])}'),
              _buildDetailRow(AppStrings.category, category['name']),
              _buildDetailRow('Wallet', wallet['name']),
              _buildDetailRow(AppStrings.date, DateFormat('dd MMM yyyy').format(txDate)),
              _buildDetailRow(AppStrings.time, DateFormat('HH:mm').format(txDate)),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: const Color(0xFFB9B9B9)),
                        padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: Text(AppStrings.close, style: TextStyle(color: const Color(0xFFB9B9B9))),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _editTransaction(transaction);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFAFCBEE),
                        padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: Text(AppStrings.edit, style: const TextStyle(color: const Color(0xFF0B0B0B), fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Delete button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _deleteTransaction(transaction);
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFEF4444)),
                    padding: const EdgeInsets.symmetric(vertical: 14)),
                  icon: const Icon(Icons.delete_outline, color: Color(0xFFEF4444)),
                  label: Text(AppStrings.deleteTransactionLabel, style: const TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14)),
          const SizedBox(width: 16),
          // The value takes the leftover width instead of its intrinsic one.
          // Two unbounded Texts in a spaceBetween Row have nothing to give up
          // when they are wider than the dialog, so a long category or wallet
          // name used to run off the edge and wrap into the label.
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _editTransaction(Map<String, dynamic> transaction) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionPage(initialTransaction: transaction),
      ),
    );
    if (result == true) {
      _loadData();
    }
  }

  void _deleteTransaction(Map<String, dynamic> transaction) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF212121),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Hapus Transaksi?'),
        content: const Text('Transaksi yang dihapus tidak dapat dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Batal', style: TextStyle(color: const Color(0xFFB9B9B9))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus', style: TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await DatabaseService.deleteTransaction(transaction['id']);
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Transaksi berhasil dihapus'),
            backgroundColor: Color(0xFF19D600),
          ),
        );
      }
    }
  }
  
}


/// What a receipt shared into MyUang became.
///
/// Shown as a sheet rather than a snackbar because there are two outcomes the
/// user has to be able to tell apart at a glance — "this is recorded" and "this
/// still needs you" — and a snackbar that slides away in four seconds cannot
/// carry that difference.
class ShareResultSheet extends StatelessWidget {
  const ShareResultSheet({
    super.key,
    required this.event,
    required this.recorded,
    required this.waiting,
    required this.onOpenPending,
  });

  final DetectedNotif event;
  final bool recorded;
  final int waiting;
  final VoidCallback onOpenPending;

  @override
  Widget build(BuildContext context) {
    final income = event.type == 'income';
    final accent = recorded
        ? (income ? SanityColors.success : SanityColors.danger)
        : SanityColors.warning;

    return Container(
      decoration: const BoxDecoration(
        color: SanityColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        SanitySpacing.xl,
        SanitySpacing.lg,
        SanitySpacing.xl,
        SanitySpacing.xl + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: SanityColors.dividerDark,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: SanitySpacing.lg),
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  recorded ? Icons.check_rounded : Icons.priority_high_rounded,
                  size: 20,
                  color: accent,
                ),
              ),
              const SizedBox(width: SanitySpacing.md),
              Expanded(
                child: Text(
                  recorded ? 'Tercatat otomatis' : 'Perlu dilengkapi',
                  style: const TextStyle(
                    color: SanityColors.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: SanitySpacing.lg),
          if (recorded)
            _recordedBody(income, accent)
          else
            _pendingBody(),
          const SizedBox(height: SanitySpacing.xl),
          if (recorded)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SanityColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: SanitySpacing.md + 2),
                ),
                child: const Text(
                  'Selesai',
                  style: TextStyle(
                    color: SanityColors.onPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SanityColors.body,
                      side: const BorderSide(color: SanityColors.dividerDark),
                      padding: const EdgeInsets.symmetric(vertical: SanitySpacing.md + 2),
                    ),
                    child: const Text('Nanti', style: TextStyle(fontSize: 15)),
                  ),
                ),
                const SizedBox(width: SanitySpacing.md),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onOpenPending,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SanityColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: SanitySpacing.md + 2),
                    ),
                    child: const Text(
                      'Lengkapi',
                      style: TextStyle(
                        color: SanityColors.onPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _recordedBody(bool income, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                income ? 'Masuk' : 'Keluar',
                style: TextStyle(
                  color: accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: SanitySpacing.md),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  '${income ? '+' : '-'} Rp ${_grouped(event.amount ?? 0)}',
                  maxLines: 1,
                  style: TextStyle(
                    color: accent,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: SanitySpacing.md),
        _row('Wallet', event.walletName.isEmpty ? '—' : event.walletName),
        _row('Keterangan', event.label),
        if (event.appLabel.isNotEmpty) _row('Dari', event.appLabel),
      ],
    );
  }

  Widget _pendingBody() {
    final reason = event.hasAmount
        ? '${event.appLabel} belum terhubung ke wallet mana pun.'
        : 'Nominalnya tidak terbaca dari yang dikirim ${event.appLabel}.';
    final extra = waiting > 1
        ? ' Masih ada ${waiting - 1} item lain di daftar menunggu.'
        : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$reason$extra',
          style: const TextStyle(color: SanityColors.body, fontSize: 13, height: 1.5),
        ),
        if (event.body.isNotEmpty) ...[
          const SizedBox(height: SanitySpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(SanitySpacing.md),
            decoration: BoxDecoration(
              color: SanityColors.canvas,
              borderRadius: SanityRadius.lgAll,
            ),
            child: Text(
              event.body,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: SanityColors.stone,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Same grouping the rest of the app uses. A locale-aware `intl` formatter
  /// would throw here: `initializeDateFormatting` is never called, so there is
  /// no `id_ID` data to format with.
  static String _grouped(double value) => value.toStringAsFixed(0).replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]}.',
      );

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: SanitySpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: const TextStyle(color: SanityColors.stone, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: SanityColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
