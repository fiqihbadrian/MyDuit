import 'package:flutter/material.dart';
import 'services/app_strings.dart';
import 'package:flutter/services.dart';
import 'services/app_strings.dart';
import 'package:intl/intl.dart';
import 'services/app_strings.dart';
import 'services/database_service.dart';
import 'services/app_strings.dart';
import 'manage_categories_page.dart';
import 'services/app_strings.dart';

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
  final TextEditingController amountController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  DateTime selectedDate = DateTime.now();
  TimeOfDay selectedTime = TimeOfDay.now();
  bool isRecurring = false;
  String? recurringPeriod;
  String? _attachmentPath;

  List<Map<String, dynamic>> wallets = [];
  List<Map<String, dynamic>> categories = [];

  @override
  void initState() {
    super.initState();
    
    // Check if editing existing transaction
    if (widget.initialTransaction != null) {
      final tx = widget.initialTransaction!;
      transactionType = tx['type'];
      selectedWalletId = tx['walletId'];
      selectedCategoryId = tx['categoryId'];
      // Format amount dengan titik
      final formatter = NumberFormat('#,###', 'id_ID');
      amountController.text = formatter.format(tx['amount'].toInt()).replaceAll(',', '.');
      descriptionController.text = tx['description'] ?? '';
      selectedDate = DateTime.parse(tx['dateTime']);
      selectedTime = TimeOfDay.fromDateTime(selectedDate);
      
      if (tx['type'] == 'transfer' && tx.containsKey('destinationWalletId')) {
        selectedDestinationWalletId = tx['destinationWalletId'];
      }
    } else {
      transactionType = widget.initialType ?? 'expense';
      selectedWalletId = widget.initialWalletId;

      if (widget.initialAmount != null && widget.initialAmount! > 0) {
        final formatter = NumberFormat('#,###', 'id_ID');
        amountController.text =
            formatter.format(widget.initialAmount!.toInt()).replaceAll(',', '.');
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
  }

  void _loadData() {
    setState(() {
      wallets = DatabaseService.getWallets();
      if (wallets.isNotEmpty && selectedWalletId == null) {
        // Only set default if not already set from initialWalletId
        selectedWalletId = wallets[0]['id'];
      }
      _updateCategories();
    });
  }

  void _updateCategories() {
    setState(() {
      categories = DatabaseService.getCategories(
        type: transactionType == 'transfer' ? 'transfer' : transactionType,
      );
      if (categories.isEmpty) {
        selectedCategoryId = null;
        return;
      }
      // A category suggested by the caller (a captured notification) is used
      // only while it belongs to the direction currently selected, so switching
      // type can never leave an income filed under an expense category.
      final suggested = widget.initialCategoryId;
      final matches = suggested != null &&
          categories.any((category) => category['id'] == suggested);
      selectedCategoryId = matches ? suggested : categories[0]['id'];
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
      backgroundColor: const Color(0xFF0B0B0B),
      appBar: AppBar(
        title: Text(
          widget.initialTransaction != null ? AppStrings.editTransaction : AppStrings.addTransaction,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Transaction Type Selector
              _buildTransactionTypeSelector(),
              
              const SizedBox(height: 24),
              
              // Amount Input
              _buildAmountInput(),
              
              const SizedBox(height: 24),
              
              // Wallet Selector
              _buildWalletSelector(),
              
              // Destination Wallet (for transfer only)
              if (transactionType == 'transfer') ...[
                const SizedBox(height: 16),
                _buildDestinationWalletSelector(),
              ],
              
              const SizedBox(height: 24),
              
              // Category Selector
              _buildCategorySelector(),
              
              const SizedBox(height: 24),
              
              // Description
              _buildDescriptionInput(),
              
              const SizedBox(height: 24),
              
              // Date & Time
              _buildDateTimePicker(),
              
              const SizedBox(height: 32),
              
              // Save Button
              _buildSaveButton(),
            ],
          ),
        ),
      ),
    );
  }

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
      backgroundColor: const Color(0xFF0B0B0B),
      appBar: AppBar(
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
            // Header card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF212121),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Icon(
                    isDeposit ? Icons.savings : Icons.account_balance_wallet,
                    color: isDeposit ? const Color(0xFFEF4444) : const Color(0xFF19D600),
                    size: 40,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${isDeposit ? '-' : '+'}Rp ${_formatGoalNumber(t['amount'])}',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: isDeposit ? const Color(0xFFEF4444) : const Color(0xFF19D600),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isDeposit ? AppStrings.addFunds : AppStrings.withdrawFunds,
                    style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildGoalDetailRow(AppStrings.type, isDeposit ? AppStrings.addFunds : AppStrings.withdrawFunds),
            _buildGoalDetailRow(AppStrings.amount, 'Rp ${_formatGoalNumber(t['amount'])}'),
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
            // Delete button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _confirmDeleteTransaction,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFEF4444)),
                  padding: const EdgeInsets.symmetric(vertical: 16)),
                icon: const Icon(Icons.delete_outline, color: Color(0xFFEF4444)),
                label: Text(
                  AppStrings.deleteTransactionLabel,
                  style: const TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold, fontSize: 16),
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

  String _formatGoalNumber(double number) {
    return number.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }

  Widget _buildTransactionTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.transactionType,
          style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildTypeChip(AppStrings.expenseLabel, 'expense', const Color(0xFFEF4444))),
            const SizedBox(width: 8),
            Expanded(child: _buildTypeChip(AppStrings.incomeLabel, 'income', const Color(0xFF19D600))),
            const SizedBox(width: 8),
            Expanded(child: _buildTypeChip(AppStrings.transfer, 'transfer', const Color(0xFFAFCBEE))),
          ],
        ),
      ],
    );
  }

  Widget _buildTypeChip(String label, String type, Color color) {
    final isSelected = transactionType == type;
    return GestureDetector(
      onTap: () {
        setState(() {
          transactionType = type;
          _updateCategories();
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.2) : const Color(0xFF212121),
          border: Border.all(color: isSelected ? color : Colors.transparent, width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isSelected ? color : const Color(0xFFB9B9B9),
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildAmountInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.amount,
          style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF212121),
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextField(
            controller: amountController,
            keyboardType: TextInputType.number,
            inputFormatters: [CurrencyInputFormatter()],
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: '0',
              hintStyle: TextStyle(color: const Color(0xFF797979)),
              prefixText: 'Rp ',
              prefixStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFFB9B9B9)),
              suffixIcon: IconButton(
                icon: Icon(Icons.calculate_outlined, color: const Color(0xFFB9B9B9)),
                onPressed: () => _showCalculator(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    amountController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  Widget _buildWalletSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.fromWallet,
          style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF212121),
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButton<String>(
            value: selectedWalletId,
            isExpanded: true,
            underline: const SizedBox(),
            dropdownColor: const Color(0xFF212121),
            items: wallets.map<DropdownMenuItem<String>>((wallet) {
              return DropdownMenuItem(
                value: wallet['id'],
                child: Row(
                  children: [
                    Icon(IconData(wallet['icon'], fontFamily: 'MaterialIcons'), 
                      color: Color(wallet['color']), size: 20),
                    const SizedBox(width: 12),
                    Text(wallet['name']),
                  ],
                ),
              );
            }).toList(),
            onChanged: (value) => setState(() => selectedWalletId = value),
          ),
        ),
      ],
    );
  }

  Widget _buildDestinationWalletSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.toWallet,
          style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF212121),
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButton<String>(
            value: selectedDestinationWalletId,
            isExpanded: true,
            underline: const SizedBox(),
            dropdownColor: const Color(0xFF212121),
            hint: const Text('Pilih dompet tujuan'),
            items: wallets.where((w) => w['id'] != selectedWalletId).map<DropdownMenuItem<String>>((wallet) {
              return DropdownMenuItem(
                value: wallet['id'],
                child: Row(
                  children: [
                    Icon(IconData(wallet['icon'], fontFamily: 'MaterialIcons'), 
                      color: Color(wallet['color']), size: 20),
                    const SizedBox(width: 12),
                    Text(wallet['name']),
                  ],
                ),
              );
            }).toList(),
            onChanged: (value) => setState(() => selectedDestinationWalletId = value),
          ),
        ),
      ],
    );
  }

  Widget _buildCategorySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              AppStrings.category,
              style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14, fontWeight: FontWeight.w600),
            ),
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ManageCategoriesPage()),
                ).then((_) => _loadData());
              },
              child: Icon(Icons.edit, size: 18, color: const Color(0xFFB9B9B9)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF212121),
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButton<String>(
            value: selectedCategoryId,
            isExpanded: true,
            underline: const SizedBox(),
            dropdownColor: const Color(0xFF212121),
            items: categories.map<DropdownMenuItem<String>>((category) {
              return DropdownMenuItem(
                value: category['id'],
                child: Row(
                  children: [
                    Icon(IconData(category['icon'], fontFamily: 'MaterialIcons'), 
                      color: Color(category['color']), size: 20),
                    const SizedBox(width: 12),
                    Text(category['name']),
                  ],
                ),
              );
            }).toList(),
            onChanged: (value) => setState(() => selectedCategoryId = value),
          ),
        ),
      ],
    );
  }

  Widget _buildDescriptionInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Keterangan (Opsional)',
          style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF212121),
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextField(
            controller: descriptionController,
            maxLines: 3,
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: 'Tambahkan catatan...',
              hintStyle: TextStyle(color: const Color(0xFF797979)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateTimePicker() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: selectedDate,
                firstDate: DateTime(2020),
                lastDate: DateTime(2030),
              );
              if (date != null) setState(() => selectedDate = date);
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF212121),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today, size: 18, color: Color(0xFFAFCBEE)),
                  const SizedBox(width: 10),
                  // A 360dp phone leaves 126dp inside this box. The icon and gap
                  // already spend 28 of it, and "27 Sep 2026" wants ~100, so the
                  // label takes the remainder and shrinks instead of overflowing.
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        DateFormat('dd MMM yyyy').format(selectedDate),
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: () async {
              final time = await showTimePicker(
                context: context,
                initialTime: selectedTime,
              );
              if (time != null) setState(() => selectedTime = time);
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF212121),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.access_time, size: 18, color: Color(0xFFAFCBEE)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        selectedTime.format(context),
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSaveButton() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _saveTransaction,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFAFCBEE),
              padding: const EdgeInsets.symmetric(vertical: 16)),
            child: Text(
              AppStrings.saveTransaction,
              style: TextStyle(color: const Color(0xFF0B0B0B), fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
        // Delete button - only shown when editing an existing transaction
        if (widget.initialTransaction != null) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _confirmDeleteTransaction,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFEF4444)),
                padding: const EdgeInsets.symmetric(vertical: 16)),
              icon: const Icon(Icons.delete_outline, color: Color(0xFFEF4444)),
              label: Text(
                AppStrings.deleteTransactionLabel,
                style: const TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ),
        ],
      ],
    );
  }

  void _saveTransaction() async {
    // Validation
    if (amountController.text.isEmpty) {
      _showError('Masukkan jumlah transaksi');
      return;
    }

    final amount = double.tryParse(amountController.text.replaceAll('.', '').replaceAll(',', ''));
    if (amount == null || amount <= 0) {
      _showError('Jumlah tidak valid');
      return;
    }

    if (transactionType == 'transfer' && selectedDestinationWalletId == null) {
      _showError('Pilih dompet tujuan');
      return;
    }

    if (transactionType == 'transfer' && selectedWalletId == selectedDestinationWalletId) {
      _showError('Dompet sumber dan tujuan tidak boleh sama');
      return;
    }

    // No balance check for expense - total balance can go negative
    // User can expense anytime, total balance will be calculated as: income - expense
    
    // Check balance for transfer - must check source wallet
    if (transactionType == 'transfer') {
      final wallet = DatabaseService.getWallet(selectedWalletId!);
      if (wallet != null && wallet['balance'] < amount) {
        _showError('Saldo wallet tidak cukup untuk transfer');
        return;
      }
    }

    // Create transaction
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
      'destinationWalletId': selectedDestinationWalletId,
      'categoryId': selectedCategoryId,
      'amount': amount,
      'description': descriptionController.text,
      'attachmentPath': _attachmentPath,
      'dateTime': dateTime.toIso8601String(),
      'isRecurring': isRecurring,
      'recurringPeriod': recurringPeriod,
    };

    // Check if editing or creating new
    if (widget.initialTransaction != null) {
      // Update existing transaction
      await DatabaseService.updateTransaction(widget.initialTransaction!['id'], transaction);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.transactionSaved), backgroundColor: Color(0xFF19D600)),
        );
      }
    } else {
      // Create new transaction
      await DatabaseService.addTransaction(transaction);
    }

    if (mounted) {
      Navigator.pop(context, true); // Return true to indicate success
    }
  }

  void _showCalculator() {
    showDialog(
      context: context,
      builder: (context) => CalculatorDialog(
        onValueSelected: (value) {
          final formatter = NumberFormat('#,###', 'id_ID');
          amountController.text = formatter.format(value).replaceAll(',', '.');
        },
      ),
    );
  }

  Future<void> _confirmDeleteTransaction() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF212121),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(AppStrings.deleteTransaction),
        content: Text(AppStrings.deleteTransactionConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.cancel, style: TextStyle(color: const Color(0xFFB9B9B9))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus', style: TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      ),
    );

    if (confirm == true && widget.initialTransaction != null) {
      await DatabaseService.deleteTransaction(widget.initialTransaction!['id']);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.transactionDeleted), backgroundColor: const Color(0xFF19D600)),
        );
        Navigator.pop(context, true); // return true to signal changes
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: const Color(0xFFEF4444)),
    );
  }
}

// Currency Input Formatter untuk format rupiah dengan titik
class CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    // Remove semua non-digit
    String digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    
    if (digitsOnly.isEmpty) {
      return newValue.copyWith(text: '');
    }

    // Format dengan titik separator
    final formatter = NumberFormat('#,###', 'id_ID');
    String formatted = formatter.format(int.parse(digitsOnly)).replaceAll(',', '.');

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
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

  void _onButtonPressed(String value) {
    setState(() {
      if (value == 'C') {
        display = '0';
        operator = '';
        firstOperand = 0;
        shouldResetDisplay = false;
      } else if (value == '⌫') {
        if (display.length > 1) {
          display = display.substring(0, display.length - 1);
        } else {
          display = '0';
        }
      } else if (['+', '-', 'x', '÷'].contains(value)) {
        firstOperand = double.parse(display.replaceAll('.', ''));
        operator = value;
        shouldResetDisplay = true;
      } else if (value == '=') {
        if (operator.isNotEmpty) {
          double secondOperand = double.parse(display.replaceAll('.', ''));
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
          display = result.toStringAsFixed(0);
          operator = '';
          shouldResetDisplay = true;
        }
      } else {
        if (shouldResetDisplay || display == '0') {
          display = value;
          shouldResetDisplay = false;
        } else {
          display += value;
        }
        // Format dengan titik
        String digitsOnly = display.replaceAll('.', '');
        if (digitsOnly.isNotEmpty) {
          final formatter = NumberFormat('#,###', 'id_ID');
          display = formatter.format(int.parse(digitsOnly)).replaceAll(',', '.');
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
            backgroundColor: bgColor ?? const Color(0xFF212121),
            padding: const EdgeInsets.symmetric(vertical: 20)),
          child: Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: textColor ?? const Color(0xFFFFFFFF),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF212121),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Display
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF0B0B0B),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                display,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Buttons
            Row(
              children: [
                _buildButton('7'),
                _buildButton('8'),
                _buildButton('9'),
                _buildButton('÷', bgColor: const Color(0xFFAFCBEE), textColor: const Color(0xFF0B0B0B)),
              ],
            ),
            Row(
              children: [
                _buildButton('4'),
                _buildButton('5'),
                _buildButton('6'),
                _buildButton('x', bgColor: const Color(0xFFAFCBEE), textColor: const Color(0xFF0B0B0B)),
              ],
            ),
            Row(
              children: [
                _buildButton('1'),
                _buildButton('2'),
                _buildButton('3'),
                _buildButton('-', bgColor: const Color(0xFFAFCBEE), textColor: const Color(0xFF0B0B0B)),
              ],
            ),
            Row(
              children: [
                _buildButton('C', bgColor: const Color(0xFFEF4444), textColor: const Color(0xFF0B0B0B)),
                _buildButton('0'),
                _buildButton('⌫'),
                _buildButton('+', bgColor: const Color(0xFFAFCBEE), textColor: const Color(0xFF0B0B0B)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: ElevatedButton(
                      onPressed: () {
                        _onButtonPressed('=');
                        Future.delayed(const Duration(milliseconds: 200), () {
                          double value = double.parse(display.replaceAll('.', ''));
                          widget.onValueSelected(value);
                          Navigator.pop(context);
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF19D600),
                        padding: const EdgeInsets.symmetric(vertical: 20)),
                      child: Text(
                        '= OK',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0B0B0B),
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
