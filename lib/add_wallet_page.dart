import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'services/database_service.dart';
import 'services/notification_service.dart';
import 'widgets/icon_picker.dart';
import 'widgets/wallet_color_section.dart';
import 'widgets/wallet_link_section.dart';

class AddWalletPage extends StatefulWidget {
  const AddWalletPage({super.key});

  @override
  State<AddWalletPage> createState() => _AddWalletPageState();
}

class _AddWalletPageState extends State<AddWalletPage> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController balanceController = TextEditingController();
  int selectedIcon = Icons.wallet.codePoint;
  int selectedColor = 0xFF9EC8FF;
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0B),
      appBar: AppBar(
        title: const Text('Tambah Wallet', style: TextStyle(fontWeight: FontWeight.bold)),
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
            Text('Nama Wallet', style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14, fontWeight: FontWeight.w600)),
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
                  hintText: 'Contoh: BCA, GoPay, Dana',
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Balance
            Text('Saldo Awal (Opsional)', style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14, fontWeight: FontWeight.w600)),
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
            Text('Icon', style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14, fontWeight: FontWeight.w600)),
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
            
            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _addWallet,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFAFCBEE),
                  padding: const EdgeInsets.symmetric(vertical: 16)),
                child: const Text(
                  'Tambah Wallet',
                  style: TextStyle(color: const Color(0xFF0B0B0B), fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addWallet() async {
    if (nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nama wallet'), backgroundColor: Color(0xFFEF4444)),
      );
      return;
    }

    // Remove thousand separators and parse
    final balance = double.tryParse(balanceController.text.replaceAll('.', '')) ?? 0;

    await DatabaseService.addWallet(
      nameController.text,
      selectedIcon,
      selectedColor,
      balance,
      linkedApps: linkedApps,
    );

    if (mounted) {
      Navigator.pop(context, true);
    }

    // Detached on purpose: the listener config must never block the form.
    unawaited(NotificationService.syncConfig());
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
