import 'package:flutter/material.dart';
import 'services/app_strings.dart';
import 'package:flutter/services.dart';
import 'services/app_strings.dart';
import 'package:intl/intl.dart';
import 'services/app_strings.dart';
import 'services/database_service.dart';
import 'services/app_strings.dart';
import 'widgets/icon_picker.dart';
import 'services/app_strings.dart';
import 'widgets/color_picker.dart';
import 'services/app_strings.dart';

class AddGoalPage extends StatefulWidget {
  final Map<String, dynamic>? initialGoal;
  
  const AddGoalPage({super.key, this.initialGoal});

  @override
  State<AddGoalPage> createState() => _AddGoalPageState();
}

class _AddGoalPageState extends State<AddGoalPage> {
  final nameController = TextEditingController();
  final targetController = TextEditingController();
  final descriptionController = TextEditingController();
  
  int selectedIcon = Icons.flag.codePoint;
  int selectedColor = 0xFFAFCBEE;
  DateTime? selectedDeadline;

  @override
  void initState() {
    super.initState();
    if (widget.initialGoal != null) {
      final goal = widget.initialGoal!;
      nameController.text = goal['name'];
      selectedIcon = goal['icon'];
      selectedColor = goal['color'];
      final formatter = NumberFormat('#,###', 'id_ID');
      targetController.text = formatter.format(goal['targetAmount'].toInt()).replaceAll(',', '.');
      descriptionController.text = goal['description'] ?? '';
      if (goal['deadline'] != null) {
        selectedDeadline = DateTime.parse(goal['deadline']);
      }
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    targetController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0B),
      appBar: AppBar(
        title: Text(
          widget.initialGoal != null ? 'Edit Target' : AppStrings.addGoal,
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
            // Goal Name
            _buildSectionTitle(AppStrings.goalName),
            const SizedBox(height: 12),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                hintText: 'Misal: Liburan ke Bali, HP Baru',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: const Color(0xFF212121),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Target Amount
            _buildSectionTitle(AppStrings.targetAmount),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF212121),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: targetController,
                keyboardType: TextInputType.number,
                inputFormatters: [_CurrencyInputFormatter()],
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: '0',
                  hintStyle: TextStyle(color: const Color(0xFF797979)),
                  prefixText: 'Rp ',
                  prefixStyle: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFB9B9B9),
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Icon Selector
            _buildSectionTitle('Icon'),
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
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Color(selectedColor).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        IconData(selectedIcon, fontFamily: 'MaterialIcons'),
                        color: Color(selectedColor),
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text('Pilih Icon', style: TextStyle(fontSize: 16)),
                    const Spacer(),
                    Icon(Icons.arrow_forward_ios, size: 16, color: const Color(0xFFB9B9B9)),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Color Selector
            _buildSectionTitle('Warna'),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () async {
                final result = await showDialog<int>(
                  context: context,
                  builder: (context) => ColorPickerDialog(initialColor: selectedColor),
                );
                if (result != null) {
                  setState(() => selectedColor = result);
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
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Color(selectedColor),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0x3DFFFFFF), width: 2),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text('Pilih Warna', style: TextStyle(fontSize: 16)),
                    const Spacer(),
                    Icon(Icons.arrow_forward_ios, size: 16, color: const Color(0xFFB9B9B9)),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Deadline (Optional)
            _buildSectionTitle('Deadline (Opsional)'),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: selectedDeadline ?? DateTime.now().add(const Duration(days: 30)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 3650)), // 10 years
                );
                if (date != null) {
                  setState(() => selectedDeadline = date);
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
                    const Icon(Icons.calendar_today, color: Color(0xFFAFCBEE)),
                    const SizedBox(width: 12),
                    Text(
                      selectedDeadline != null
                          ? DateFormat('dd MMMM yyyy').format(selectedDeadline!)
                          : 'Pilih tanggal target',
                      style: TextStyle(
                        fontSize: 16,
                        color: selectedDeadline != null ? const Color(0xFFFFFFFF) : const Color(0xFFB9B9B9),
                      ),
                    ),
                    const Spacer(),
                    if (selectedDeadline != null)
                      IconButton(
                        icon: const Icon(Icons.clear, size: 20, color: const Color(0xFFB9B9B9)),
                        onPressed: () => setState(() => selectedDeadline = null),
                      ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Description (Optional)
            _buildSectionTitle('Catatan (Opsional)'),
            const SizedBox(height: 12),
            TextField(
              controller: descriptionController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Tambahkan catatan atau motivasi...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: const Color(0xFF212121),
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveGoal,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFAFCBEE),
                  padding: const EdgeInsets.symmetric(vertical: 16)),
                child: Text(
                  widget.initialGoal != null ? AppStrings.saveChanges : 'Buat Target',
                  style: const TextStyle(
                    color: const Color(0xFF0B0B0B),
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: const Color(0xFFB9B9B9),
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  void _saveGoal() async {
    if (nameController.text.isEmpty) {
      _showError('Masukkan nama target');
      return;
    }

    if (targetController.text.isEmpty) {
      _showError('Masukkan target jumlah');
      return;
    }

    final targetAmount = double.tryParse(
      targetController.text.replaceAll('.', '').replaceAll(',', ''),
    );
    
    if (targetAmount == null || targetAmount <= 0) {
      _showError('Target jumlah tidak valid');
      return;
    }

    if (widget.initialGoal != null) {
      // Update existing goal
      await DatabaseService.updateGoal(
        widget.initialGoal!['id'],
        {
          'name': nameController.text,
          'icon': selectedIcon,
          'color': selectedColor,
          'targetAmount': targetAmount,
          'deadline': selectedDeadline?.toIso8601String(),
          'description': descriptionController.text.isEmpty ? null : descriptionController.text,
        },
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.goalUpdated),
            backgroundColor: Color(0xFF19D600),
          ),
        );
      }
    } else {
      // Create new goal
      await DatabaseService.addGoal(
        nameController.text,
        selectedIcon,
        selectedColor,
        targetAmount,
        selectedDeadline,
        descriptionController.text.isEmpty ? null : descriptionController.text,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.goalCreated),
            backgroundColor: Color(0xFF19D600),
          ),
        );
      }
    }

    if (mounted) {
      Navigator.pop(context, true);
    }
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

// Currency Input Formatter
class _CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    String digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    
    if (digitsOnly.isEmpty) {
      return newValue.copyWith(text: '');
    }

    final formatter = NumberFormat('#,###', 'id_ID');
    String formatted = formatter.format(int.parse(digitsOnly)).replaceAll(',', '.');

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
