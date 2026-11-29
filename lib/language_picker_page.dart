import 'package:flutter/material.dart';
import 'services/language_service.dart';
import 'services/app_strings.dart';

class LanguagePickerPage extends StatefulWidget {
  const LanguagePickerPage({super.key});

  @override
  State<LanguagePickerPage> createState() => _LanguagePickerPageState();
}

class _LanguagePickerPageState extends State<LanguagePickerPage> {
  String selectedLanguage = LanguageService.currentLanguage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0B),
      appBar: AppBar(
        title: Text(AppStrings.language, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          const SizedBox(height: 16),
          _buildLanguageOption('en', 'English', '🇬🇧'),
          _buildLanguageOption('id', 'Indonesia', '🇮🇩'),
          const SizedBox(height: 32),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: selectedLanguage != LanguageService.currentLanguage
                    ? () async {
                        await LanguageService.setLanguage(selectedLanguage);
                        if (mounted) {
                          // Return true to indicate language changed
                          Navigator.pop(context, true);
                        }
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFAFCBEE),
                  padding: const EdgeInsets.symmetric(vertical: 16)),
                child: Text(
                  AppStrings.save,
                  style: const TextStyle(
                    color: const Color(0xFF0B0B0B),
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageOption(String code, String name, String flag) {
    final isSelected = selectedLanguage == code;
    
    return GestureDetector(
      onTap: () => setState(() => selectedLanguage = code),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF212121),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFFAFCBEE) : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Text(
              flag,
              style: const TextStyle(fontSize: 32),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? const Color(0xFFAFCBEE) : const Color(0xFFFFFFFF),
                ),
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle,
                color: Color(0xFFAFCBEE),
                size: 24,
              ),
          ],
        ),
      ),
    );
  }
}
