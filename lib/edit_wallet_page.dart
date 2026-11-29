import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'services/database_service.dart';
import 'services/app_strings.dart';
import 'services/notification_service.dart';
import 'widgets/icon_picker.dart';
import 'widgets/wallet_color_section.dart';
import 'widgets/wallet_link_section.dart';

class EditWalletPage extends StatefulWidget {
  final String walletId;
  final String currentName;
  final double currentBalance;
  final int currentIcon;
  final int currentColor;

  const EditWalletPage({
    super.key,
    required this.walletId,
    required this.currentName,
    required this.currentBalance,
    required this.currentIcon,
    required this.currentColor,
  });

  @override
  State<EditWalletPage> createState() => _EditWalletPageState();
}

class _EditWalletPageState extends State<EditWalletPage> {
  late TextEditingController nameController;
  late TextEditingController balanceController;
  late int selectedIcon;
  late int selectedColor;
  List<String> linkedApps = [];

  final List<int> colorOptions = [
    0xFF9EC8FF, // Blue
    0xFFFFD4A3, // Beige
    0xFFB8A5FF, // Purple
    0xFF4285F4, // Bright Blue
    0xFF19D600, // Green
    0xFFF59E0B, // Orange
  ];

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.currentName);
    
    // Format balance dengan titik ribuan
    final formatter = NumberFormat('#,###', 'id_ID');
    final formattedBalance = formatter.format(widget.currentBalance.toInt()).replaceAll(',', '.');
    balanceController = TextEditingController(text: formattedBalance);
    
    selectedIcon = widget.currentIcon;
    selectedColor = widget.currentColor;

    final stored = DatabaseService.getWallet(widget.walletId)?['linkedApps'];
    if (stored is List) {
      linkedApps = stored.whereType<String>().toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0B),
      appBar: AppBar(
        title: Text(AppStrings.editWallet, style: const TextStyle(fontWeight: FontWeight.bold)),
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
            // Preview
            Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Color(selectedColor).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  IconData(selectedIcon, fontFamily: 'MaterialIcons'),
                  color: Color(selectedColor),
                  size: 48,
                ),
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Name
            Text(AppStrings.walletName, style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF212121),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  hintText: 'Masukkan nama wallet',
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Balance
            Text(AppStrings.initialBalance, style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF212121),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: balanceController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  ThousandsSeparatorInputFormatter(),
                ],
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  hintText: '0',
                  prefixText: 'Rp ',
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Icon Picker
            Text(AppStrings.icon, style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () async {
                final result = await showDialog<int>(
                  context: context,
                  builder: (context) => IconPickerDialog(initialIcon: selectedIcon),
                );
                if (result != null) {
                  setState(() => selectedIcon = result);
                }
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF212121),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF353535)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Color(selectedColor).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        IconData(selectedIcon, fontFamily: 'MaterialIcons'),
                        color: Color(selectedColor),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text('Pilih Icon', style: TextStyle(color: const Color(0xFFFFFFFF))),
                    const Spacer(),
                    Icon(Icons.arrow_forward_ios, size: 16, color: const Color(0xFFB9B9B9)),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Color
            WalletColorSection(
              color: Color(selectedColor),
              presets: colorOptions.map((value) => Color(value)).toList(),
              onChanged: (color) => setState(() => selectedColor = color.toARGB32()),
            ),

            const SizedBox(height: 32),

            WalletLinkSection(
              selected: linkedApps,
              onChanged: (apps) => setState(() => linkedApps = apps),
            ),

            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _confirmDeleteWallet,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFEF4444), width: 2),
                  padding: const EdgeInsets.symmetric(vertical: 16)),
                child: const Text(
                  'Hapus Wallet',
                  style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveWallet,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFAFCBEE),
                  padding: const EdgeInsets.symmetric(vertical: 16)),
                child: Text(
                  AppStrings.saveChanges,
                  style: const TextStyle(color: const Color(0xFF0B0B0B), fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _saveWallet() async {
    if (nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.enterWalletName), backgroundColor: const Color(0xFFEF4444)),
      );
      return;
    }

    // Remove thousand separators and parse
    final balance = double.tryParse(balanceController.text.replaceAll('.', '')) ?? 0;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    await DatabaseService.updateWallet(widget.walletId, {
      'name': nameController.text,
      'balance': balance,
      'icon': selectedIcon,
      'color': selectedColor,
      'linkedApps': linkedApps,
    });

    if (!mounted) return;

    messenger.showSnackBar(
      SnackBar(content: Text(AppStrings.walletSaved), backgroundColor: const Color(0xFF19D600)),
    );
    navigator.pop(true);

    // The listener keeps its own copy of the wallet links. Pushing it must not
    // hold up the save, so it runs detached and never throws.
    unawaited(NotificationService.syncConfig());
  }

  void _confirmDeleteWallet() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF212121),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Hapus Wallet?'),
        content: Text('Apakah kamu yakin ingin menghapus wallet "${nameController.text}"? Transaksi terkait akan tetap ada.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Batal', style: TextStyle(color: const Color(0xFFB9B9B9))),
          ),
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);
              await DatabaseService.deleteWallet(widget.walletId);
              if (!mounted) return;
              navigator.pop(); // Close dialog
              navigator.pop(true); // Close EditWalletPage
              messenger.showSnackBar(
                const SnackBar(
                  content: Text('Wallet berhasil dihapus'),
                  backgroundColor: Color(0xFF19D600),
                ),
              );
              unawaited(NotificationService.syncConfig());
            },
            child: const Text('Hapus', style: TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    balanceController.dispose();
    super.dispose();
  }
}

// Format ribuan otomatis saat input
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  final NumberFormat _formatter = NumberFormat('#,###', 'id_ID');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    // Parse angka dari input (hapus semua non-digit)
    final number = int.tryParse(newValue.text.replaceAll(RegExp(r'[^0-9]'), ''));
    if (number == null) {
      return oldValue;
    }

    // Format dengan titik ribuan
    final formattedText = _formatter.format(number).replaceAll(',', '.');

    return TextEditingValue(
      text: formattedText,
      selection: TextSelection.collapsed(offset: formattedText.length),
    );
  }
}
