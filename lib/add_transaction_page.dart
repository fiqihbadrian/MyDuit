import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'manage_categories_page.dart';
import 'services/app_strings.dart';
import 'services/database_service.dart';
import 'theme/sanity_theme.dart';

class AddTransactionPage extends StatefulWidget {
  final String? initialWalletId;
  final String? initialType;
  final Map<String, dynamic>? initialTransaction;
  final double? initialAmount;
  final String? initialDescription;
  final String? initialCategoryId;

  /// A receipt image captured from a share, carried onto the record so the
  /// proof stays attached to the transaction it came from.
  final String? initialAttachmentPath;

  const AddTransactionPage({
    super.key,
    this.initialWalletId,
    this.initialType,
    this.initialTransaction,
    this.initialAmount,
    this.initialDescription,
    this.initialCategoryId,
    this.initialAttachmentPath,
  });

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  late String transactionType;
  String? selectedWalletId;
  String? selectedDestinationWalletId;
  String? selectedCategoryId;
  String? _suggestedCategoryId;
  final TextEditingController amountController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final FocusNode _amountFocus = FocusNode();
  final ScrollController _scroll = ScrollController();
  DateTime selectedDate = DateTime.now();
  TimeOfDay selectedTime = TimeOfDay.now();
  bool isRecurring = false;
  String? recurringPeriod;
  String? _attachmentPath;
  bool _saving = false;
  String? _error;

  List<Map<String, dynamic>> wallets = [];
  List<Map<String, dynamic>> categories = [];

  bool get _isEditing => widget.initialTransaction != null;
  bool get _isTransfer => transactionType == 'transfer';

  @override
  void initState() {
    super.initState();

    if (_isEditing) {
      final tx = widget.initialTransaction!;
      final type = (tx['type'] ?? 'expense').toString();
      transactionType =
          (type == 'income' || type == 'expense' || type == 'transfer')
              ? type
              : 'expense';
      selectedWalletId = tx['walletId']?.toString();
      _suggestedCategoryId = tx['categoryId']?.toString();
      amountController.text = _groupDigits(
          ((tx['amount'] as num?) ?? 0).toInt().toString());
      descriptionController.text = (tx['description'] ?? '').toString();
      final dt = DateTime.tryParse((tx['dateTime'] ?? '').toString());
      if (dt != null) {
        selectedDate = dt;
        selectedTime = TimeOfDay.fromDateTime(dt);
      }
      if (transactionType == 'transfer') {
        selectedDestinationWalletId = tx['destinationWalletId']?.toString();
      }
    } else {
      transactionType = widget.initialType ?? 'expense';
      if (transactionType != 'income' &&
          transactionType != 'expense' &&
          transactionType != 'transfer') {
        transactionType = 'expense';
      }
      selectedWalletId = widget.initialWalletId;
      _suggestedCategoryId = widget.initialCategoryId;

      if (widget.initialAmount != null && widget.initialAmount! > 0) {
        amountController.text =
            _groupDigits(widget.initialAmount!.toInt().toString());
      }
      if (widget.initialDescription != null) {
        descriptionController.text = widget.initialDescription!;
      }
    }

    // The receipt outlives the edit: an existing transaction keeps its own
    // attachment unless a new one was handed in.
    _attachmentPath =
        (widget.initialTransaction?['attachmentPath'] as String?) ??
            widget.initialAttachmentPath;

    _loadData();

    // Langsung siap ketik nominal untuk transaksi baru.
    if (!_isEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _amountFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    amountController.dispose();
    descriptionController.dispose();
    _amountFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  static String _groupDigits(String digits) {
    var d = digits.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.isEmpty) return '';
    d = d.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final b = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i > 0 && (d.length - i) % 3 == 0) b.write('.');
      b.write(d[i]);
    }
    return b.toString();
  }

  String _rp(num n) {
    final neg = n < 0;
    final s = _groupDigits(n.abs().toStringAsFixed(0));
    return '${neg ? '-' : ''}Rp $s';
  }

  void _loadData() {
    final list = DatabaseService.getWallets();
    setState(() {
      wallets = list;
      if (list.isEmpty) {
        selectedWalletId = null;
        selectedDestinationWalletId = null;
      } else {
        if (selectedWalletId == null ||
            !list.any((w) => w['id'] == selectedWalletId)) {
          selectedWalletId = list.first['id'] as String;
        }
        if (selectedDestinationWalletId != null &&
            (selectedDestinationWalletId == selectedWalletId ||
                !list.any((w) => w['id'] == selectedDestinationWalletId))) {
          selectedDestinationWalletId = null;
        }
      }
      _refreshCategories();
    });
  }

  void _refreshCategories() {
    if (_isTransfer) {
      categories = [];
      selectedCategoryId = null;
      return;
    }
    categories = DatabaseService.getCategories(type: transactionType);
    if (categories.isEmpty) {
      selectedCategoryId = null;
      return;
    }
    final suggested = _suggestedCategoryId;
    final suggestedOk =
        suggested != null && categories.any((c) => c['id'] == suggested);
    final currentOk = selectedCategoryId != null &&
        categories.any((c) => c['id'] == selectedCategoryId);
    if (suggestedOk) {
      selectedCategoryId = suggested;
    } else if (!currentOk) {
      selectedCategoryId = categories.first['id'] as String;
    }
    _suggestedCategoryId = null;
  }

  void _selectType(String type) {
    if (transactionType == type) return;
    setState(() {
      transactionType = type;
      _suggestedCategoryId = null;
      selectedCategoryId = null;
      _error = null;
      if (type == 'transfer') {
        categories = [];
        selectedCategoryId = null;
        if (selectedDestinationWalletId == null) {
          final others =
              wallets.where((w) => w['id'] != selectedWalletId).toList();
          selectedDestinationWalletId =
              others.isEmpty ? null : others.first['id'] as String;
        }
      } else {
        selectedDestinationWalletId = null;
        _refreshCategories();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Goal transactions (deposit/withdraw) cannot be safely edited via the
    // normal form (they carry a goalId and no categoryId). Show a read-only
    // detail view with a delete button instead.
    if (widget.initialTransaction != null) {
      final t = widget.initialTransaction!;
      if (t['type'] == 'goal_deposit' || t['type'] == 'goal_withdraw') {
        return _buildGoalTransactionView();
      }
    }
    return Scaffold(
      backgroundColor: SanityColors.canvas,
      appBar: AppBar(
        backgroundColor: SanityColors.canvas,
        foregroundColor: SanityColors.ink,
        elevation: 0,
        title: Text(
          _isEditing ? AppStrings.editTransaction : AppStrings.addTransaction,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: AppStrings.deleteTransactionLabel,
              icon: const Icon(Icons.delete_outline,
                  color: SanityColors.danger),
              onPressed: _confirmDeleteTransaction,
            ),
        ],
      ),
      body: SingleChildScrollView(
        controller: _scroll,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_error != null) _buildErrorBanner(),
            _buildTransactionTypeSelector(),
            const SizedBox(height: 18),
            _buildAmountInput(),
            const SizedBox(height: 18),
            _buildWalletSection(),
            if (_isTransfer) ...[
              const SizedBox(height: 18),
              _buildDestinationWalletSection(),
            ],
            if (!_isTransfer) ...[
              const SizedBox(height: 18),
              _buildCategorySection(),
            ],
            const SizedBox(height: 18),
            _buildDescriptionInput(),
            const SizedBox(height: 18),
            _buildDateTimeSection(),
          ],
        ),
      ),
      bottomNavigationBar: _buildSaveBar(),
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: SanityColors.danger.withOpacity(0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SanityColors.danger.withOpacity(0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: SanityColors.danger, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _error!,
              style: const TextStyle(
                  color: SanityColors.ink, fontSize: 12.5, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String label, {Widget? trailing}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
              color: SanityColors.body,
              fontSize: 13,
              fontWeight: FontWeight.w600),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _buildTransactionTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel(AppStrings.transactionType),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildTypeChip(AppStrings.expenseLabel, 'expense',
                  const Color(0xFFEF4444), Icons.trending_down_rounded),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildTypeChip(AppStrings.incomeLabel, 'income',
                  const Color(0xFF19D600), Icons.trending_up_rounded),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildTypeChip(AppStrings.transfer, 'transfer',
                  SanityColors.primary, Icons.swap_horiz_rounded),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTypeChip(String label, String type, Color color, IconData icon) {
    final isSelected = transactionType == type;
    return GestureDetector(
      onTap: () => _selectType(type),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.18) : SanityColors.surfaceCard,
          border: Border.all(
              color: isSelected ? color : SanityColors.dividerDark, width: 1.5),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: isSelected ? color : SanityColors.stone),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isSelected ? color : SanityColors.body,
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel(AppStrings.amount),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: SanityColors.surfaceCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: SanityColors.dividerDark),
          ),
          child: Row(
            children: [
              const Text(
                'Rp',
                style: TextStyle(
                  color: SanityColors.body,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: amountController,
                  focusNode: _amountFocus,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  autofocus: false,
                  inputFormatters: [CurrencyInputFormatter()],
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  onSubmitted: (_) =>
                      FocusScope.of(context).requestFocus(FocusNode()),
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: SanityColors.ink),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: '0',
                    hintStyle: TextStyle(color: SanityColors.stone),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Kalkulator',
                icon: const Icon(Icons.calculate_outlined,
                    color: SanityColors.body),
                onPressed: _showCalculator,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _walletIcon(Map<String, dynamic> w) {
    final screen = w['icon'] as int?;
    final color = Color((w['color'] as int?) ?? 0xFFAFCBEE);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withOpacity(0.18),
        shape: BoxShape.circle,
      ),
      child: Icon(
        screen != null
            ? IconData(screen, fontFamily: 'MaterialIcons')
            : Icons.account_balance_wallet,
        color: color,
        size: 19,
      ),
    );
  }

  Widget _buildWalletSection() {
    if (wallets.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionLabel(AppStrings.fromWallet),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: SanityColors.surfaceCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: SanityColors.dividerDark),
            ),
            child: const Text(
              'Belum ada dompet. Tambahkan dompet dulu sebelum mencatat transaksi.',
              style: TextStyle(color: SanityColors.body, fontSize: 12.5),
            ),
          ),
        ],
      );
    }
    final wallet = wallets.firstWhere(
      (w) => w['id'] == selectedWalletId,
      orElse: () => wallets.first,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel(_isTransfer ? 'Dari Dompet' : AppStrings.fromWallet),
        const SizedBox(height: 10),
        _pickerTile(
          keyValue: 'wallet',
          leading: _walletIcon(wallet),
          title: (wallet['name'] ?? '').toString(),
          subtitle: 'Saldo ${_rp((wallet['balance'] as num?) ?? 0)}',
          onTap: () => _pickWallet(destination: false),
        ),
      ],
    );
  }

  Widget _buildDestinationWalletSection() {
    final options =
        wallets.where((w) => w['id'] != selectedWalletId).toList();
    if (options.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionLabel(AppStrings.toWallet),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: SanityColors.surfaceCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: SanityColors.dividerDark),
            ),
            child: const Text(
              'Butuh minimal dua dompet untuk transfer.',
              style: TextStyle(color: SanityColors.body, fontSize: 12.5),
            ),
          ),
        ],
      );
    }
    final dest = selectedDestinationWalletId == null
        ? null
        : options.firstWhere(
            (w) => w['id'] == selectedDestinationWalletId,
            orElse: () => options.first,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel(AppStrings.toWallet),
        const SizedBox(height: 10),
        _pickerTile(
          keyValue: 'dest',
          leading: dest == null
              ? const Icon(Icons.account_balance_wallet_outlined,
                  color: SanityColors.stone, size: 20)
              : _walletIcon(dest),
          title: dest == null
              ? 'Pilih dompet tujuan'
              : (dest['name'] ?? '').toString(),
          subtitle: dest == null
              ? 'Ketuk untuk memilih'
              : 'Saldo ${_rp((dest['balance'] as num?) ?? 0)}',
          muted: dest == null,
          onTap: () => _pickWallet(destination: true),
        ),
      ],
    );
  }

  Widget _pickerTile({
    required String keyValue,
    required Widget leading,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool muted = false,
  }) {
    return GestureDetector(
      key: ValueKey('picker-$keyValue'),
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: SanityColors.surfaceCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: SanityColors.dividerDark),
        ),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: muted ? SanityColors.body : SanityColors.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                        color: SanityColors.stone, fontSize: 11.5),
                  ),
                ],
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded,
                color: SanityColors.stone, size: 22),
          ],
        ),
      ),
    );
  }

  Future<void> _pickWallet({required bool destination}) async {
    final options = destination
        ? wallets.where((w) => w['id'] != selectedWalletId).toList()
        : wallets;
    if (options.isEmpty) return;
    final currentId = destination ? selectedDestinationWalletId : selectedWalletId;
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: SanityColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: SanityColors.stone,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  destination ? AppStrings.toWallet : AppStrings.fromWallet,
                  style: const TextStyle(
                    color: SanityColors.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 8),
                itemCount: options.length,
                itemBuilder: (_, i) {
                  final w = options[i];
                  final selected = w['id'] == currentId;
                  return ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
                    leading: _walletIcon(w),
                    title: Text(
                      (w['name'] ?? '').toString(),
                      style: const TextStyle(
                          color: SanityColors.ink, fontSize: 14),
                    ),
                    subtitle: Text(
                      'Saldo ${_rp((w['balance'] as num?) ?? 0)}',
                      style: const TextStyle(
                          color: SanityColors.stone, fontSize: 11.5),
                    ),
                    trailing: selected
                        ? const Icon(Icons.check_circle_rounded,
                            color: SanityColors.primary, size: 20)
                        : null,
                    onTap: () => Navigator.pop(ctx, w['id'] as String),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (destination) {
        selectedDestinationWalletId = picked;
      } else {
        selectedWalletId = picked;
        if (selectedDestinationWalletId == picked) {
          selectedDestinationWalletId = null;
        }
      }
      _error = null;
    });
  }

  Widget _buildCategorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel(
          AppStrings.category,
          trailing: GestureDetector(
            onTap: _openManageCategories,
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 4, horizontal: 2),
              child: Row(
                children: [
                  Icon(Icons.edit_outlined, size: 15, color: SanityColors.body),
                  SizedBox(width: 4),
                  Text(
                    'Kelola',
                    style: TextStyle(color: SanityColors.body, fontSize: 11.5),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (categories.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: SanityColors.surfaceCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: SanityColors.dividerDark),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Belum ada kategori untuk tipe ini.',
                    style: TextStyle(color: SanityColors.body, fontSize: 12.5),
                  ),
                ),
                TextButton(
                  onPressed: _openManageCategories,
                  child: const Text(
                    'Tambah',
                    style: TextStyle(
                        color: SanityColors.primary,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: categories.map((c) {
              final selected = c['id'] == selectedCategoryId;
              final color = Color((c['color'] as int?) ?? 0xFFAFCBEE);
              final icon = c['icon'] as int?;
              return GestureDetector(
                key: ValueKey('cat-${c['id']}'),
                onTap: () => setState(() {
                  selectedCategoryId = c['id'] as String;
                  _error = null;
                }),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                  decoration: BoxDecoration(
                    color: selected
                        ? SanityColors.primary.withOpacity(0.16)
                        : SanityColors.surfaceCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? SanityColors.primary
                          : SanityColors.dividerDark,
                      width: selected ? 1.4 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon != null
                            ? IconData(icon, fontFamily: 'MaterialIcons')
                            : Icons.category_outlined,
                        color: selected ? SanityColors.primary : color,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        (c['name'] ?? '').toString(),
                        style: TextStyle(
                          color: selected
                              ? SanityColors.ink
                              : SanityColors.body,
                          fontSize: 12.5,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  Future<void> _openManageCategories() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ManageCategoriesPage()),
    );
    if (!mounted) return;
    _loadData();
  }

  Widget _buildDescriptionInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel('${AppStrings.description} (Opsional)'),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: SanityColors.surfaceCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: SanityColors.dividerDark),
          ),
          child: TextField(
            controller: descriptionController,
            maxLines: 2,
            minLines: 1,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(color: SanityColors.ink, fontSize: 14),
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'Contoh: makan siang, bensin, gaji...',
              hintStyle: TextStyle(color: SanityColors.stone, fontSize: 13),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 13),
            ),
          ),
        ),
      ],
    );
  }

  String _dateLabel(DateTime d) =>
      '${d.day} ${AppStrings.getMonthName(d.month)} ${d.year}';

  Widget _buildDateTimeSection() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = DateTime(
        selectedDate.year, selectedDate.month, selectedDate.day);
    final isToday = picked == today;
    final isYesterday = picked == today.subtract(const Duration(days: 1));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel('${AppStrings.date} & ${AppStrings.time}'),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _dateTimeTile(
                icon: Icons.calendar_today_outlined,
                label: _dateLabel(selectedDate),
                onTap: _pickDate,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _dateTimeTile(
                icon: Icons.access_time_rounded,
                label: '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}',
                onTap: _pickTime,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _quickDateChip('Hari ini', isToday,
                () => setState(() => selectedDate = now)),
            const SizedBox(width: 8),
            _quickDateChip(
                'Kemarin',
                isYesterday,
                () => setState(() => selectedDate =
                    now.subtract(const Duration(days: 1)))),
          ],
        ),
      ],
    );
  }

  Widget _dateTimeTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: SanityColors.surfaceCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: SanityColors.dividerDark),
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: SanityColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(color: SanityColors.ink, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickDateChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? SanityColors.primary.withOpacity(0.16)
              : SanityColors.surfaceCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? SanityColors.primary : SanityColors.dividerDark,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? SanityColors.primary : SanityColors.body,
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5, 12, 31),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: SanityColors.primary,
            onPrimary: SanityColors.onPrimary,
            surface: SanityColors.surface,
            onSurface: SanityColors.ink,
          ),
        ),
        child: child!,
      ),
    );
    if (date != null && mounted) setState(() => selectedDate = date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: selectedTime,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: SanityColors.primary,
            onPrimary: SanityColors.onPrimary,
            surface: SanityColors.surface,
            onSurface: SanityColors.ink,
          ),
        ),
        child: child!,
      ),
    );
    if (time != null && mounted) setState(() => selectedTime = time);
  }

  Widget _buildSaveBar() {
    return Container(
      decoration: const BoxDecoration(
        color: SanityColors.canvas,
        border: Border(top: BorderSide(color: SanityColors.dividerDark)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              key: const ValueKey('save-transaction'),
              onPressed: _saving ? null : _saveTransaction,
              style: ElevatedButton.styleFrom(
                backgroundColor: SanityColors.primary,
                foregroundColor: SanityColors.onPrimary,
                disabledBackgroundColor: SanityColors.stone,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.2, color: SanityColors.onPrimary),
                    )
                  : Text(
                      AppStrings.saveTransaction,
                      style: const TextStyle(
                          color: SanityColors.onPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 15),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveTransaction() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();

    final digits = amountController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final amount = double.tryParse(digits) ?? 0;

    String? error;
    if (digits.isEmpty || amount <= 0) {
      error = 'Masukkan jumlah transaksi yang valid';
    } else if (wallets.isEmpty || selectedWalletId == null) {
      error = 'Belum ada dompet. Tambahkan dompet dulu.';
    } else if (_isTransfer) {
      if (selectedDestinationWalletId == null) {
        error = 'Pilih dompet tujuan';
      } else if (selectedWalletId == selectedDestinationWalletId) {
        error = 'Dompet sumber dan tujuan tidak boleh sama';
      } else {
        final wallet = DatabaseService.getWallet(selectedWalletId!);
        final balance = (wallet?['balance'] as num?) ?? 0;
        if (balance < amount) {
          error = 'Saldo ${wallet?['name'] ?? 'dompet'} tidak cukup '
              '(tersedia ${_rp(balance)})';
        }
      }
    }

    if (error != null) {
      setState(() => _error = error);
      if (_scroll.hasClients) {
        _scroll.animateTo(0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut);
      }
      return;
    }

    setState(() {
      _error = null;
      _saving = true;
    });

    final dateTime = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      selectedTime.hour,
      selectedTime.minute,
    );

    final transaction = {
      'type': transactionType,
      'walletId': selectedWalletId,
      'destinationWalletId': _isTransfer ? selectedDestinationWalletId : null,
      'categoryId': _isTransfer ? null : selectedCategoryId,
      'amount': amount,
      'description': descriptionController.text.trim(),
      'attachmentPath': _attachmentPath,
      'dateTime': dateTime.toIso8601String(),
      'isRecurring': isRecurring,
      'recurringPeriod': recurringPeriod,
    };

    try {
      if (_isEditing) {
        await DatabaseService.updateTransaction(
            widget.initialTransaction!['id'], transaction);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppStrings.transactionSaved),
              backgroundColor: SanityColors.success,
            ),
          );
        }
      } else {
        await DatabaseService.addTransaction(transaction);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal menyimpan: $e';
      });
    }
  }

  void _showCalculator() {
    showDialog(
      context: context,
      builder: (ctx) => CalculatorDialog(
        onValueSelected: (value) {
          if (!mounted) return;
          setState(() {
            amountController.text = value <= 0
                ? ''
                : _groupDigits(value.round().toString());
            _error = null;
          });
        },
      ),
    );
  }

  Future<void> _confirmDeleteTransaction() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SanityColors.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(AppStrings.deleteTransaction),
        content: Text(AppStrings.deleteTransactionConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppStrings.cancel,
                style: const TextStyle(color: SanityColors.body)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus',
                style: TextStyle(color: SanityColors.danger)),
          ),
        ],
      ),
    );

    if (confirm == true && widget.initialTransaction != null) {
      await DatabaseService.deleteTransaction(widget.initialTransaction!['id']);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.transactionDeleted),
            backgroundColor: SanityColors.success,
          ),
        );
        Navigator.pop(context, true);
      }
    }
  }

  // --------------------------------------------------------------- goal view

  Widget _buildGoalTransactionView() {
    final t = widget.initialTransaction!;
    final isDeposit = t['type'] == 'goal_deposit';
    final wallet = DatabaseService.getWallets().firstWhere(
      (w) => w['id'] == t['walletId'],
      orElse: () => {'name': 'Unknown'},
    );
    final goal = DatabaseService.getGoal(t['goalId']);
    final txDate = DateTime.parse(t['dateTime']);

    return Scaffold(
      backgroundColor: SanityColors.canvas,
      appBar: AppBar(
        backgroundColor: SanityColors.canvas,
        foregroundColor: SanityColors.ink,
        elevation: 0,
        title: Text(
          AppStrings.transactionDetails,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: SanityColors.surfaceCard,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Icon(
                    isDeposit ? Icons.savings : Icons.account_balance_wallet,
                    color: isDeposit ? SanityColors.danger : SanityColors.success,
                    size: 40,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${isDeposit ? '-' : '+'}Rp ${_groupDigits(t['amount'].toString())}',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color:
                          isDeposit ? SanityColors.danger : SanityColors.success,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isDeposit ? AppStrings.addFunds : AppStrings.withdrawFunds,
                    style: const TextStyle(
                        color: SanityColors.body, fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildGoalDetailRow(AppStrings.type,
                isDeposit ? AppStrings.addFunds : AppStrings.withdrawFunds),
            _buildGoalDetailRow(
                AppStrings.amount, _rp((t['amount'] as num?) ?? 0)),
            _buildGoalDetailRow('Target', goal != null ? goal['name'] : 'Unknown'),
            _buildGoalDetailRow(AppStrings.fromWallet, wallet['name']),
            _buildGoalDetailRow(
              AppStrings.date,
              '${txDate.day}/${txDate.month}/${txDate.year}',
            ),
            _buildGoalDetailRow(
              AppStrings.time,
              '${txDate.hour.toString().padLeft(2, '0')}:${txDate.minute.toString().padLeft(2, '0')}',
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _confirmDeleteTransaction,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: SanityColors.danger),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                icon: const Icon(Icons.delete_outline,
                    color: SanityColors.danger),
                label: Text(
                  AppStrings.deleteTransactionLabel,
                  style: const TextStyle(
                      color: SanityColors.danger,
                      fontWeight: FontWeight.bold,
                      fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(color: SanityColors.body, fontSize: 14),
            ),
          ),
          const Text(': ', style: TextStyle(color: SanityColors.body)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                  color: SanityColors.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

// Currency Input Formatter untuk format rupiah dengan titik, kursor tidak
// melompat ke akhir saat user menyunting di tengah angka.
class CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final raw = newValue.text;
    var digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }
    // Batasi panjang digit supaya tidak overflow.
    if (digits.length > 13) {
      digits = digits.substring(0, 13);
    }
    final cursor = newValue.selection.baseOffset.clamp(0, raw.length).toInt();
    final digitsBefore = raw
        .substring(0, cursor)
        .replaceAll(RegExp(r'[^0-9]'), '')
        .length;
    final formatted = _AddTransactionPageState._groupDigits(digits);
    var offset = 0;
    var seen = 0;
    final target = digitsBefore.clamp(0, digits.length);
    while (offset < formatted.length && seen < target) {
      if (formatted[offset] != '.') seen++;
      offset++;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}

// Calculator Dialog
class CalculatorDialog extends StatefulWidget {
  final Function(double) onValueSelected;

  const CalculatorDialog({super.key, required this.onValueSelected});

  @override
  State<CalculatorDialog> createState() => _CalculatorDialogState();
}

class _CalculatorDialogState extends State<CalculatorDialog> {
  String display = '0';
  String operator = '';
  double firstOperand = 0;
  bool shouldResetDisplay = false;
  bool _closing = false;

  static String _group(String digits) =>
      _AddTransactionPageState._groupDigits(digits);

  void _onButtonPressed(String value) {
    setState(() {
      if (value == 'C') {
        display = '0';
        operator = '';
        firstOperand = 0;
        shouldResetDisplay = false;
      } else if (value == '⌫') {
        final digits = display.replaceAll('.', '');
        if (digits.length > 1) {
          display = _group(digits.substring(0, digits.length - 1));
        } else {
          display = '0';
        }
      } else if (['+', '-', 'x', '÷'].contains(value)) {
        firstOperand = double.parse(display.replaceAll('.', ''));
        operator = value;
        shouldResetDisplay = true;
      } else if (value == '=') {
        if (operator.isNotEmpty) {
          final secondOperand = double.parse(display.replaceAll('.', ''));
          double result = 0;
          switch (operator) {
            case '+':
              result = firstOperand + secondOperand;
              break;
            case '-':
              result = firstOperand - secondOperand;
              break;
            case 'x':
              result = firstOperand * secondOperand;
              break;
            case '÷':
              result = secondOperand != 0 ? firstOperand / secondOperand : 0;
              break;
          }
          if (result < 0) result = 0;
          display = _group(result.round().toString());
          operator = '';
          shouldResetDisplay = true;
        }
      } else {
        if (shouldResetDisplay || display == '0') {
          display = value;
          shouldResetDisplay = false;
        } else {
          display = _group('${display.replaceAll('.', '')}$value');
        }
      }
    });
  }

  Widget _buildButton(String value, {Color? bgColor, Color? textColor}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: ElevatedButton(
          onPressed: () => _onButtonPressed(value),
          style: ElevatedButton.styleFrom(
            backgroundColor: bgColor ?? SanityColors.surfaceCard,
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: textColor ?? SanityColors.ink,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: SanityColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: SanityColors.canvas,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (operator.isNotEmpty)
                    Text(
                      '${_group(firstOperand.round().toString())} $operator',
                      style: const TextStyle(
                          color: SanityColors.stone, fontSize: 13),
                    ),
                  Text(
                    display,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: SanityColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              _buildButton('7'),
              _buildButton('8'),
              _buildButton('9'),
              _buildButton('÷',
                  bgColor: SanityColors.primary,
                  textColor: SanityColors.onPrimary),
            ]),
            Row(children: [
              _buildButton('4'),
              _buildButton('5'),
              _buildButton('6'),
              _buildButton('x',
                  bgColor: SanityColors.primary,
                  textColor: SanityColors.onPrimary),
            ]),
            Row(children: [
              _buildButton('1'),
              _buildButton('2'),
              _buildButton('3'),
              _buildButton('-',
                  bgColor: SanityColors.primary,
                  textColor: SanityColors.onPrimary),
            ]),
            Row(children: [
              _buildButton('C',
                  bgColor: SanityColors.danger, textColor: SanityColors.onError),
              _buildButton('0'),
              _buildButton('⌫'),
              _buildButton('+',
                  bgColor: SanityColors.primary,
                  textColor: SanityColors.onPrimary),
            ]),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: ElevatedButton(
                      onPressed: _closing
                          ? null
                          : () {
                              setState(() => _closing = true);
                              _onButtonPressed('=');
                              final value =
                                  double.tryParse(display.replaceAll('.', '')) ??
                                      0;
                              widget.onValueSelected(value);
                              Navigator.pop(context);
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SanityColors.success,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        '= OK',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: SanityColors.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
