import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'dart:math';

class DatabaseService {
  static const String walletsBox = 'wallets';
  static const String categoriesBox = 'categories';
  static const String transactionsBox = 'transactions';
  static const String profileBox = 'profile';
  static const String goalsBox = 'goals';
  static const String pendingNotifsBox = 'pending_notifs';
  static const String budgetsBox = 'budgets';
  static const String sharedGoalsBox = 'shared_goals';
  static const String sharedMembersBox = 'shared_members';
  static const String sharedEntriesBox = 'shared_entries';
  static const String aiChatBoxName = 'ai_chat';

  static Future<Box> openAiChatBox() async {
    if (Hive.isBoxOpen(aiChatBoxName)) return Hive.box(aiChatBoxName);
    return await Hive.openBox(aiChatBoxName);
  }

  static Future<void> init() async {
    await Hive.initFlutter();
    
    await Hive.openBox(walletsBox);
    await Hive.openBox(categoriesBox);
    await Hive.openBox(transactionsBox);
    await Hive.openBox(profileBox);
    await Hive.openBox(goalsBox);
    await Hive.openBox(pendingNotifsBox);
    await Hive.openBox(budgetsBox);
    await Hive.openBox(sharedGoalsBox);
    await Hive.openBox(sharedMembersBox);
    await Hive.openBox(sharedEntriesBox);
    await Hive.openBox(aiChatBoxName);
    
    // Initialize with default data if empty
    await _initializeDefaultData();
  }

  static Future<void> _initializeDefaultData() async {
    final wallets = Hive.box(walletsBox);
    final categories = Hive.box(categoriesBox);

    // Initialize default wallets with 0 balance
    if (wallets.isEmpty) {
      await wallets.put('wallet_1', {
        'id': 'wallet_1',
        'name': 'Bank Account',
        'icon': Icons.account_balance.codePoint,
        'color': 0xFF9EC8FF,
        'balance': 0.0,
        'createdAt': DateTime.now().toIso8601String(),
      });

      await wallets.put('wallet_2', {
        'id': 'wallet_2',
        'name': 'E-Wallet',
        'icon': Icons.wallet.codePoint,
        'color': 0xFFFFD4A3,
        'balance': 0.0,
        'createdAt': DateTime.now().toIso8601String(),
      });

      await wallets.put('wallet_3', {
        'id': 'wallet_3',
        'name': 'Emergency Fund',
        'icon': Icons.savings.codePoint,
        'color': 0xFFB8A5FF,
        'balance': 0.0,
        'createdAt': DateTime.now().toIso8601String(),
      });

      await wallets.put('wallet_4', {
        'id': 'wallet_4',
        'name': 'Cash',
        'icon': Icons.money.codePoint,
        'color': 0xFF4285F4,
        'balance': 0.0,
        'createdAt': DateTime.now().toIso8601String(),
      });
    }

    // Initialize default categories
    if (categories.isEmpty) {
      // Expense categories
      await categories.put('cat_1', {
        'id': 'cat_1',
        'name': 'Makanan & Minuman',
        'icon': Icons.restaurant.codePoint,
        'color': 0xFFF59E0B,
        'type': 'expense',
      });

      await categories.put('cat_2', {
        'id': 'cat_2',
        'name': 'Transport',
        'icon': Icons.directions_car.codePoint,
        'color': 0xFF2196F3,
        'type': 'expense',
      });

      await categories.put('cat_3', {
        'id': 'cat_3',
        'name': 'Belanja',
        'icon': Icons.shopping_bag.codePoint,
        'color': 0xFF9C27B0,
        'type': 'expense',
      });

      await categories.put('cat_4', {
        'id': 'cat_4',
        'name': 'Tagihan',
        'icon': Icons.receipt.codePoint,
        'color': 0xFFFFC107,
        'type': 'expense',
      });

      await categories.put('cat_5', {
        'id': 'cat_5',
        'name': 'Hiburan',
        'icon': Icons.movie.codePoint,
        'color': 0xFFE91E63,
        'type': 'expense',
      });

      // Income categories
      await categories.put('cat_6', {
        'id': 'cat_6',
        'name': 'Gaji',
        'icon': Icons.work.codePoint,
        'color': 0xFF19D600,
        'type': 'income',
      });

      await categories.put('cat_7', {
        'id': 'cat_7',
        'name': 'Bonus',
        'icon': Icons.card_giftcard.codePoint,
        'color': 0xFF19D600,
        'type': 'income',
      });

      await categories.put('cat_8', {
        'id': 'cat_8',
        'name': 'Investasi',
        'icon': Icons.trending_up.codePoint,
        'color': 0xFF19D600,
        'type': 'income',
      });

      // Transfer category
      await categories.put('cat_9', {
        'id': 'cat_9',
        'name': 'Transfer',
        'icon': Icons.swap_horiz.codePoint,
        'color': 0xFFAFCBEE,
        'type': 'transfer',
      });
    }
  }

  // Wallet operations
  static List<Map<String, dynamic>> getWallets() {
    final box = Hive.box(walletsBox);
    var walletList = box.values.cast<Map<dynamic, dynamic>>().map((e) => Map<String, dynamic>.from(e)).toList();
    
    // Ensure all wallets have displayOrder, assign if missing
    for (int i = 0; i < walletList.length; i++) {
      if (walletList[i]['displayOrder'] == null) {
        walletList[i]['displayOrder'] = i;
      }
    }
    
    // Sort by displayOrder
    walletList.sort((a, b) => (a['displayOrder'] ?? 0).compareTo(b['displayOrder'] ?? 0));
    
    return walletList;
  }

  static Map<String, dynamic>? getWallet(String id) {
    final box = Hive.box(walletsBox);
    final wallet = box.get(id);
    return wallet != null ? Map<String, dynamic>.from(wallet) : null;
  }

  static Future<void> updateWalletBalance(String walletId, double newBalance) async {
    final box = Hive.box(walletsBox);
    final wallet = box.get(walletId);
    if (wallet != null) {
      wallet['balance'] = newBalance;
      await box.put(walletId, wallet);
    }
  }

  static Future<void> updateWallet(String walletId, Map<String, dynamic> updates) async {
    final box = Hive.box(walletsBox);
    final wallet = box.get(walletId);
    if (wallet != null) {
      wallet.addAll(updates);
      await box.put(walletId, wallet);
    }
  }

  // Update wallet order positions
  static Future<void> updateWalletOrders(List<Map<String, dynamic>> wallets) async {
    final box = Hive.box(walletsBox);
    for (int i = 0; i < wallets.length; i++) {
      final wallet = wallets[i];
      wallet['displayOrder'] = i;
      await box.put(wallet['id'], wallet);
    }
  }

  static Future<String> addWallet(
    String name,
    int icon,
    int color,
    double initialBalance, {
    List<String> linkedApps = const [],
  }) async {
    final box = Hive.box(walletsBox);
    final id = 'wallet_${DateTime.now().millisecondsSinceEpoch}';
    
    // Get current max order
    final wallets = getWallets();
    int maxOrder = 0;
    for (var wallet in wallets) {
      if (wallet['displayOrder'] != null && wallet['displayOrder'] > maxOrder) {
        maxOrder = wallet['displayOrder'];
      }
    }
    
    await box.put(id, {
      'id': id,
      'name': name,
      'icon': icon,
      'color': color,
      'balance': initialBalance,
      'displayOrder': maxOrder + 1,
      'linkedApps': linkedApps,
      'createdAt': DateTime.now().toIso8601String(),
    });
    
    return id;
  }

  static Future<void> deleteWallet(String walletId) async {
    final box = Hive.box(walletsBox);
    await box.delete(walletId);
  }

  // Category operations
  static List<Map<String, dynamic>> getCategories({String? type}) {
    final box = Hive.box(categoriesBox);
    var categories = box.values.cast<Map<dynamic, dynamic>>().map((e) => Map<String, dynamic>.from(e)).toList();
    
    // Ensure all categories have displayOrder, assign if missing
    for (int i = 0; i < categories.length; i++) {
      if (categories[i]['displayOrder'] == null) {
        categories[i]['displayOrder'] = i;
      }
    }
    
    if (type != null) {
      categories = categories.where((cat) => cat['type'] == type).toList();
    }
    
    // Sort by displayOrder
    categories.sort((a, b) => (a['displayOrder'] ?? 0).compareTo(b['displayOrder'] ?? 0));
    
    return categories;
  }

  static Map<String, dynamic>? getCategory(String id) {
    final raw = Hive.box(categoriesBox).get(id);
    if (raw == null) return null;
    return Map<String, dynamic>.from(raw as Map);
  }

  /// Writes a category under a caller-chosen id.
  ///
  /// Unlike [addCategory] the id is not generated here: notification categories
  /// are referenced by the native listener, so the id has to survive restarts.
  static Future<void> putCategory(Map<String, dynamic> category) async {
    if (category['displayOrder'] == null) {
      int maxOrder = 0;
      for (final cat in getCategories()) {
        final order = cat['displayOrder'];
        if (order is int && order > maxOrder) maxOrder = order;
      }
      category['displayOrder'] = maxOrder + 1;
    }
    await Hive.box(categoriesBox).put(category['id'], category);
  }

  static Future<String> addCategory(String name, int icon, int color, String type) async {
    final box = Hive.box(categoriesBox);
    final id = 'cat_${DateTime.now().millisecondsSinceEpoch}';
    
    // Get current max order
    final categories = getCategories();
    int maxOrder = 0;
    for (var cat in categories) {
      if (cat['displayOrder'] != null && cat['displayOrder'] > maxOrder) {
        maxOrder = cat['displayOrder'];
      }
    }
    
    await box.put(id, {
      'id': id,
      'name': name,
      'icon': icon,
      'color': color,
      'type': type,
      'displayOrder': maxOrder + 1,
    });
    
    return id;
  }

  static Future<void> updateCategory(String categoryId, Map<String, dynamic> updates) async {
    final box = Hive.box(categoriesBox);
    final category = box.get(categoryId);
    if (category != null) {
      category.addAll(updates);
      await box.put(categoryId, category);
    }
  }

  static Future<void> deleteCategory(String categoryId) async {
    final box = Hive.box(categoriesBox);
    await box.delete(categoryId);
  }

  // Update category order positions (0..n-1 for the given list)
  static Future<void> updateCategoryOrders(List<Map<String, dynamic>> categories) async {
    final box = Hive.box(categoriesBox);
    for (int i = 0; i < categories.length; i++) {
      categories[i]['displayOrder'] = i;
      await box.put(categories[i]['id'], categories[i]);
    }
  }

  // Transaction operations
  /// [createdAt] keeps the ordering honest for transactions rebuilt from a
  /// notification that arrived while the app was closed.
  ///
  /// [applyAutoSave] is false when the caller is the auto-save itself or an
  /// import: an imported income must not silently spawn a deposit that the
  /// file never contained.
  static Future<String> addTransaction(Map<String, dynamic> transaction, {String? createdAt, bool applyAutoSave = true}) async {
    final box = Hive.box(transactionsBox);
    final id = 'tx_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(1000)}';
    transaction['id'] = id;
    transaction['createdAt'] = createdAt ?? DateTime.now().toIso8601String();
    
    await box.put(id, transaction);
    
    // Update wallet balances
    await _updateWalletBalances(transaction);

    if (applyAutoSave) await _applyAutoSaveRule(transaction);
    
    return id;
  }

  /// Sisihan otomatis tepat setelah pemasukan tercatat.
  ///
  /// Kenapa di sini dan bukan di akhir minggu: sisihan yang menunggu "sisa"
  /// tidak akan pernah terjadi, karena sisa itu selalu nol. Uangnya harus
  /// pindah sebelum sempat dilihat sebagai saldo yang bisa dipakai.
  ///
  /// Sekali per minggu, bukan sekali per transaksi: pemasukan user datang
  /// dalam dua potongan (rekening + tunai) di hari yang sama, dan memotong
  /// dua kali akan menyisihkan dua kali lipat dari yang direncanakan.
  static Future<void> _applyAutoSaveRule(Map<String, dynamic> transaction) async {
    if (transaction['type'] != 'income') return;

    final plan = getWeeklyPlan();
    if (plan['autoSaveEnabled'] != true) return;

    final amount = (plan['autoSaveAmount'] as num?)?.toDouble() ?? 0.0;
    if (amount <= 0) return;

    final goalId = plan['autoSaveGoalId'] as String?;
    if (goalId == null) return;

    final goal = getGoal(goalId);
    if (goal == null) return;

    // Sudah menyisihkan minggu ini? Jangan potong lagi.
    final raw = transaction['dateTime'];
    final at = raw == null
        ? DateTime.now()
        : (DateTime.tryParse(raw.toString()) ?? DateTime.now());
    final weekStart = DateTime(at.year, at.month, at.day)
        .subtract(Duration(days: at.weekday - DateTime.monday));
    final end = weekStart.add(const Duration(days: 7));
    final alreadySaved = getTransactions(goalId: goalId).any((tx) {
      if (tx['description'] != 'Sisihan otomatis') return false;
      final d = DateTime.tryParse((tx['dateTime'] ?? tx['createdAt']).toString());
      return d != null && !d.isBefore(weekStart) && d.isBefore(end);
    });
    if (alreadySaved) return;

    // Tidak boleh menyisihkan lebih dari yang baru masuk, atau lebih dari
    // yang benar-benar masih ada di wallet itu.
    final income = (transaction['amount'] as num).toDouble();
    final wallet = getWallet(transaction['walletId']);
    if (wallet == null) return;

    var save = amount > income ? income : amount;
    final balance = (wallet['balance'] as num).toDouble();
    if (balance < save) save = balance;
    if (save <= 0) return;

    await addTransaction({
      'type': 'goal_deposit',
      'walletId': transaction['walletId'],
      'destinationWalletId': null,
      'categoryId': null,
      'goalId': goalId,
      'amount': save,
      'description': 'Sisihan otomatis',
      'attachmentPath': null,
      'dateTime': at.toIso8601String(),
      'isRecurring': false,
      'recurringPeriod': null,
    }, applyAutoSave: false);
  }

  static Future<void> updateTransaction(String transactionId, Map<String, dynamic> updatedTransaction) async {
    final box = Hive.box(transactionsBox);
    final oldTransaction = box.get(transactionId);
    
    if (oldTransaction != null) {
      // Reverse old transaction balance changes
      await _reverseWalletBalances(Map<String, dynamic>.from(oldTransaction));
      
      // Update transaction
      updatedTransaction['id'] = transactionId;
      updatedTransaction['createdAt'] = oldTransaction['createdAt']; // Keep original creation time
      await box.put(transactionId, updatedTransaction);
      
      // Apply new transaction balance changes
      await _updateWalletBalances(updatedTransaction);
    }
  }

  static Future<void> deleteTransaction(String transactionId) async {
    final box = Hive.box(transactionsBox);
    final transaction = box.get(transactionId);
    
    if (transaction != null) {
      // Reverse balance changes
      await _reverseWalletBalances(Map<String, dynamic>.from(transaction));
      
      // Delete transaction
      await box.delete(transactionId);
    }
  }

  static Future<void> _reverseWalletBalances(Map<String, dynamic> transaction) async {
    final type = transaction['type'];
    final amount = transaction['amount'];
    final walletId = transaction['walletId'];
    
    if (type == 'income') {
      // Reverse income: subtract from wallet
      final wallet = getWallet(walletId);
      if (wallet != null) {
        await updateWalletBalance(walletId, wallet['balance'] - amount);
      }
    } else if (type == 'expense') {
      // Reverse expense: add back to wallet
      final wallet = getWallet(walletId);
      if (wallet != null) {
        await updateWalletBalance(walletId, wallet['balance'] + amount);
      }
    } else if (type == 'transfer') {
      // Reverse transfer
      final destinationWalletId = transaction['destinationWalletId'];
      
      final sourceWallet = getWallet(walletId);
      final destWallet = getWallet(destinationWalletId);
      
      if (sourceWallet != null && destWallet != null) {
        await updateWalletBalance(walletId, sourceWallet['balance'] + amount);
        await updateWalletBalance(destinationWalletId, destWallet['balance'] - amount);
      }
    } else if (type == 'goal_deposit') {
      // Reverse deposit: add back to wallet, subtract from goal
      final goalId = transaction['goalId'];
      final wallet = getWallet(walletId);
      final goal = getGoal(goalId);
      
      if (wallet != null) {
        await updateWalletBalance(walletId, wallet['balance'] + amount);
      }
      // Only subtract from goal if it still exists
      if (goal != null) {
        await updateGoalAmount(goalId, goal['currentAmount'] - amount);
      }
    } else if (type == 'goal_withdraw') {
      // Reverse withdraw: subtract from wallet, add back to goal
      final goalId = transaction['goalId'];
      final wallet = getWallet(walletId);
      final goal = getGoal(goalId);
      
      if (wallet != null) {
        await updateWalletBalance(walletId, wallet['balance'] - amount);
      }
      // Only add back to goal if it still exists
      if (goal != null) {
        await updateGoalAmount(goalId, goal['currentAmount'] + amount);
      }
    }
  }

  static Future<void> _updateWalletBalances(Map<String, dynamic> transaction) async {
    final type = transaction['type'];
    final amount = transaction['amount'];
    final walletId = transaction['walletId'];
    
    if (type == 'income') {
      // Income: tambah ke wallet yang dipilih
      final wallet = getWallet(walletId);
      if (wallet != null) {
        await updateWalletBalance(walletId, wallet['balance'] + amount);
      }
    } else if (type == 'expense') {
      // Expense: kurangi dari wallet yang dipilih (boleh negatif)
      final wallet = getWallet(walletId);
      if (wallet != null) {
        await updateWalletBalance(walletId, wallet['balance'] - amount);
      }
    } else if (type == 'transfer') {
      final destinationWalletId = transaction['destinationWalletId'];
      
      final sourceWallet = getWallet(walletId);
      final destWallet = getWallet(destinationWalletId);
      
      if (sourceWallet != null && destWallet != null) {
        await updateWalletBalance(walletId, sourceWallet['balance'] - amount);
        await updateWalletBalance(destinationWalletId, destWallet['balance'] + amount);
      }
    } else if (type == 'goal_deposit') {
      // Deposit to goal: kurangi dari wallet, tambah ke goal
      final goalId = transaction['goalId'];
      final wallet = getWallet(walletId);
      final goal = getGoal(goalId);
      
      if (wallet != null && goal != null) {
        await updateWalletBalance(walletId, wallet['balance'] - amount);
        await updateGoalAmount(goalId, goal['currentAmount'] + amount);
      }
    } else if (type == 'goal_withdraw') {
      // Withdraw from goal: tambah ke wallet, kurangi dari goal
      final goalId = transaction['goalId'];
      final wallet = getWallet(walletId);
      final goal = getGoal(goalId);
      
      if (wallet != null && goal != null) {
        await updateWalletBalance(walletId, wallet['balance'] + amount);
        await updateGoalAmount(goalId, goal['currentAmount'] - amount);
      }
    }
  }

  static List<Map<String, dynamic>> getTransactions({String? walletId, String? goalId}) {
    final box = Hive.box(transactionsBox);
    var transactions = box.values.cast<Map<dynamic, dynamic>>().map((e) => Map<String, dynamic>.from(e)).toList();
    
    if (walletId != null) {
      transactions = transactions.where((tx) => 
        tx['walletId'] == walletId || tx['destinationWalletId'] == walletId
      ).toList();
    }
    
    if (goalId != null) {
      transactions = transactions.where((tx) => tx['goalId'] == goalId).toList();
    }
    
    // Sort by createdAt (actual creation time) descending - newest first
    transactions.sort((a, b) {
      final aTime = DateTime.parse(a['createdAt']);
      final bTime = DateTime.parse(b['createdAt']);
      return bTime.compareTo(aTime); // Descending order
    });
    
    return transactions;
  }

  static double getTotalBalance() {
    // Total balance = sum of all wallet balances (including negative)
    final wallets = getWallets();
    return wallets.fold(0.0, (sum, wallet) => sum + wallet['balance']);
  }

  static double getTotalIncome() {
    final transactions = getTransactions();
    return transactions
        .where((tx) => tx['type'] == 'income')
        .fold(0.0, (sum, tx) => sum + tx['amount']);
  }

  static double getTotalExpense() {
    final transactions = getTransactions();
    return transactions
        .where((tx) => tx['type'] == 'expense')
        .fold(0.0, (sum, tx) => sum + tx['amount']);
  }

  /// Totals for the current calendar month only, so the home summary starts
  /// from zero on the 1st. All-time figures live in Analytics.
  static double getMonthlyIncome({DateTime? now}) =>
      _getMonthlyTotal('income', now);

  static double getMonthlyExpense({DateTime? now}) =>
      _getMonthlyTotal('expense', now);

  static double _getMonthlyTotal(String type, DateTime? now) {
    final ref = now ?? DateTime.now();
    return getTransactions()
        .where((tx) => tx['type'] == type && _isSameMonth(tx, ref))
        .fold(0.0, (sum, tx) => sum + (tx['amount'] as num));
  }

  static bool _isSameMonth(Map<String, dynamic> tx, DateTime ref) {
    // dateTime is the date the user picked; createdAt is the fallback for
    // records imported or rebuilt without one.
    final raw = tx['dateTime'] ?? tx['createdAt'];
    final date = raw == null ? null : DateTime.tryParse(raw.toString());
    return date != null && date.year == ref.year && date.month == ref.month;
  }

  // Profile operations
  static Map<String, dynamic> getProfile() {
    final box = Hive.box(profileBox);
    final profile = box.get('user_profile');
    if (profile != null) {
      return Map<String, dynamic>.from(profile);
    }
    // Default profile
    return {
      'name': 'John Doe',
      'email': 'john.doe@email.com',
      'phone': '',
    };
  }

  static Future<void> updateProfile(Map<String, dynamic> profile) async {
    final box = Hive.box(profileBox);
    await box.put('user_profile', profile);
  }

  // Export/Import operations
  static Map<String, dynamic> exportAllData() {
    return {
      'version': '1.0.3',
      'exportDate': DateTime.now().toIso8601String(),
      'profile': getProfile(),
      'wallets': getWallets(),
      'categories': getCategories(),
      'transactions': getTransactions(),
      'goals': getGoals(),
    };
  }

  // Alias for Google Drive service
  static Map<String, dynamic> exportData() => exportAllData();

  static Future<void> importAllData(Map<String, dynamic> data) async {
    // Clear existing data
    await Hive.box(walletsBox).clear();
    await Hive.box(categoriesBox).clear();
    await Hive.box(transactionsBox).clear();
    await Hive.box(profileBox).clear();
    await Hive.box(goalsBox).clear();

    // Import profile
    if (data.containsKey('profile')) {
      await updateProfile(data['profile']);
    }

    // Import wallets
    if (data.containsKey('wallets')) {
      final wallets = data['wallets'] as List;
      for (var wallet in wallets) {
        await Hive.box(walletsBox).put(wallet['id'], wallet);
      }
    }

    // Import categories
    if (data.containsKey('categories')) {
      final categories = data['categories'] as List;
      for (var category in categories) {
        await Hive.box(categoriesBox).put(category['id'], category);
      }
    }

    // Import transactions
    if (data.containsKey('transactions')) {
      final transactions = data['transactions'] as List;
      for (var tx in transactions) {
        await Hive.box(transactionsBox).put(tx['id'], tx);
      }
    }

    // Import goals
    if (data.containsKey('goals')) {
      final goals = data['goals'] as List;
      for (var goal in goals) {
        await Hive.box(goalsBox).put(goal['id'], goal);
      }
    }
  }

  // Alias for Google Drive service
  static Future<void> importData(Map<String, dynamic> data) => importAllData(data);

  // Clear all data
  static Future<void> clearAllData() async {
    await Hive.box(walletsBox).clear();
    await Hive.box(transactionsBox).clear();
    await Hive.box(categoriesBox).clear();
    // Don't clear profile - keep it
  }

  // Goal operations
  static List<Map<String, dynamic>> getGoals() {
    final box = Hive.box(goalsBox);
    return box.values.cast<Map<dynamic, dynamic>>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Map<String, dynamic>? getGoal(String? id) {
    if (id == null || id.isEmpty) return null;
    final box = Hive.box(goalsBox);
    final goal = box.get(id);
    return goal != null ? Map<String, dynamic>.from(goal) : null;
  }

  static Future<String> addGoal(String name, int icon, int color, double targetAmount, DateTime? deadline, String? description) async {
    final box = Hive.box(goalsBox);
    final id = 'goal_${DateTime.now().millisecondsSinceEpoch}';
    
    await box.put(id, {
      'id': id,
      'name': name,
      'icon': icon,
      'color': color,
      'targetAmount': targetAmount,
      'currentAmount': 0.0,
      'createdAt': DateTime.now().toIso8601String(),
      'deadline': deadline?.toIso8601String(),
      'description': description,
    });
    
    return id;
  }

  static Future<void> updateGoal(String goalId, Map<String, dynamic> updates) async {
    final box = Hive.box(goalsBox);
    final goal = box.get(goalId);
    if (goal != null) {
      goal.addAll(updates);
      await box.put(goalId, goal);
    }
  }

  static Future<void> updateGoalAmount(String goalId, double newAmount) async {
    final box = Hive.box(goalsBox);
    final goal = box.get(goalId);
    if (goal != null) {
      goal['currentAmount'] = newAmount;
      await box.put(goalId, goal);
    }
  }

  static Future<void> deleteGoal(String goalId) async {
    final box = Hive.box(goalsBox);
    await box.delete(goalId);
  }

  static double getTotalGoalsAmount() {
    final goals = getGoals();
    return goals.fold(0.0, (sum, goal) => sum + goal['currentAmount']);
  }

  static double getTotalGoalsTarget() {
    final goals = getGoals();
    return goals.fold(0.0, (sum, goal) => sum + goal['targetAmount']);
  }

  // ------------------------------------------------------------------
  // Weekly budgets
  //
  // One row per category. `amount` is the ceiling for a single week, because
  // this user's income lands weekly and the whole allowance resets every
  // Monday — a monthly ceiling would be four times too big to be any use as
  // a spending guard.
  // ------------------------------------------------------------------

  static List<Map<String, dynamic>> getBudgets() {
    final box = Hive.box(budgetsBox);
    return box.values
        .cast<Map<dynamic, dynamic>>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Map<String, dynamic>? getBudgetForCategory(String? categoryId) {
    if (categoryId == null) return null;
    for (final b in getBudgets()) {
      if (b['categoryId'] == categoryId) return b;
    }
    return null;
  }

  static Future<void> setBudget(
    String categoryId,
    double amount, {
    String period = 'weekly',
  }) async {
    final box = Hive.box(budgetsBox);
    final existing = getBudgetForCategory(categoryId);
    final id = existing?['id'] ?? 'budget_${DateTime.now().millisecondsSinceEpoch}';
    await box.put(id, {
      'id': id,
      'categoryId': categoryId,
      'amount': amount,
      'period': period,
      'createdAt': existing?['createdAt'] ?? DateTime.now().toIso8601String(),
    });
  }

  static Future<void> deleteBudget(String categoryId) async {
    final box = Hive.box(budgetsBox);
    final existing = getBudgetForCategory(categoryId);
    if (existing != null) await box.delete(existing['id']);
  }

  // ------------------------------------------------------------------
  // Weekly savings plan
  //
  // Stored on the profile record so it travels with export/import and with the
  // Google Drive backup without needing another Hive box.
  // ------------------------------------------------------------------

  static Map<String, dynamic> getWeeklyPlan() {
    final raw = getProfile()['weeklyPlan'];
    final plan = raw is Map
        ? Map<String, dynamic>.from(raw)
        : <String, dynamic>{};
    return {
      'weeklyIncomeTarget': (plan['weeklyIncomeTarget'] as num?)?.toDouble() ?? 0.0,
      'weeklySpendLimit': (plan['weeklySpendLimit'] as num?)?.toDouble() ?? 0.0,
      'autoSaveEnabled': plan['autoSaveEnabled'] as bool? ?? false,
      'autoSaveAmount': (plan['autoSaveAmount'] as num?)?.toDouble() ?? 0.0,
      'autoSaveGoalId': plan['autoSaveGoalId'] as String?,
      'weekStartsOn': plan['weekStartsOn'] as int? ?? DateTime.monday,
    };
  }

  static Future<void> saveWeeklyPlan(Map<String, dynamic> plan) async {
    final profile = getProfile();
    profile['weeklyPlan'] = plan;
    await updateProfile(profile);
  }
}
