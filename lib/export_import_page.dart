import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'services/database_service.dart';
import 'services/app_version.dart';

class ExportImportPage extends StatefulWidget {
  const ExportImportPage({super.key});

  @override
  State<ExportImportPage> createState() => _ExportImportPageState();
}

class _ExportImportPageState extends State<ExportImportPage> {
  bool isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        title: const Text(
          'Export & Import Data',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Export Section
            _buildSectionCard(
              icon: Icons.upload_file,
              title: 'Export Data',
              description: 'Download semua data kamu sebagai file backup',
              buttonText: 'Export Data',
              buttonColor: const Color(0xFFAFCBEE),
              onPressed: _exportData,
            ),

            const SizedBox(height: 16),

            // Import Section
            _buildSectionCard(
              icon: Icons.download,
              title: 'Import Data',
              description: 'Restore data dari file backup sebelumnya',
              buttonText: 'Import Data',
              buttonColor: const Color(0xFF19D600),
              onPressed: _importData,
            ),

            const SizedBox(height: 24),

            // Warning
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFEF4444).withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: const Color(0xFFEF4444),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Import data akan menghapus semua data yang ada saat ini!',
                      style: TextStyle(
                        color: const Color(0xFFA1A1A6),
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(color: Color(0xFFAFCBEE)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required String description,
    required String buttonText,
    required Color buttonColor,
    required VoidCallback onPressed,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: buttonColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: buttonColor, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: const Color(0xFFFFFFFF),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        color: const Color(0xFFA1A1A6),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: buttonColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(
                buttonText,
                style: const TextStyle(
                  color: const Color(0xFF000000),
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _exportData() async {
    // Show confirmation dialog with location options
    final exportOption = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Export Data',
          style: TextStyle(color: const Color(0xFFFFFFFF)),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Export semua data kamu sebagai file backup JSON.',
              style: TextStyle(color: const Color(0xFFA1A1A6)),
            ),
            const SizedBox(height: 16),
            Text(
              'Data yang akan di-export:',
              style: TextStyle(
                color: const Color(0xFFA1A1A6),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...[
              '• Profile',
              '• Wallet',
              '• Transaksi',
              '• Kategori',
              '• Goals',
            ].map(
              (item) => Padding(
                padding: const EdgeInsets.only(left: 8, bottom: 4),
                child: Text(
                  item,
                  style: TextStyle(
                    color: const Color(0xFFA1A1A6),
                    fontSize: 13,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFAFCBEE).withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFAFCBEE).withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.folder, color: Color(0xFFAFCBEE), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Lokasi: Download/',
                      style: TextStyle(
                        color: const Color(0xFFA1A1A6),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Batal',
              style: TextStyle(color: const Color(0xFFA1A1A6)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'share'),
            child: const Text(
              'Pilih Lokasi',
              style: TextStyle(color: Color(0xFFAFCBEE)),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, 'download'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFAFCBEE),
            ),
            child: const Text(
              'Export',
              style: TextStyle(
                color: const Color(0xFF000000),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (exportOption == null) return;

    setState(() => isLoading = true);

    try {
      // Get all data from database
      final data = {
        'profile': DatabaseService.getProfile(),
        'wallets': DatabaseService.getWallets(),
        'transactions': DatabaseService.getTransactions(),
        'categories': DatabaseService.getCategories(),
        'goals': DatabaseService.getGoals(),
        'exportDate': DateTime.now().toIso8601String(),
        'version': kAppVersion,
      };

      // Convert to JSON
      final jsonString = jsonEncode(data);
      final fileName =
          'myuang_backup_${DateTime.now().millisecondsSinceEpoch}.json';

      if (exportOption == 'share') {
        // Option 1: Let user choose directory (like import)
        String? selectedDirectory = await FilePicker.platform.getDirectoryPath(
          dialogTitle: 'Pilih Folder Penyimpanan',
        );

        if (selectedDirectory == null) {
          // User cancelled the picker
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('⚠️ Export dibatalkan'),
                backgroundColor: Color(0xFFF59E0B),
              ),
            );
          }
          return;
        }

        // Save to chosen directory
        final file = File('$selectedDirectory/$fileName');
        await file.writeAsString(jsonString);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '✅ Data berhasil di-export!\n📂 Lokasi: $selectedDirectory/$fileName',
              ),
              backgroundColor: const Color(0xFF19D600),
              duration: const Duration(seconds: 5),
            ),
          );
        }
      } else {
        // Option 2: Save to Download folder (default)
        // Request storage permission based on Android version
        if (Platform.isAndroid) {
          var status = await Permission.storage.status;
          if (!status.isGranted) {
            status = await Permission.storage.request();

            if (!status.isGranted) {
              status = await Permission.manageExternalStorage.request();
            }

            if (!status.isGranted) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      '❌ Izin ditolak. Aktifkan izin penyimpanan di Pengaturan untuk export data.',
                    ),
                    backgroundColor: Color(0xFFEF4444),
                    duration: Duration(seconds: 4),
                  ),
                );
              }
              return;
            }
          }
        }

        // Save to Downloads folder
        String? downloadsPath;
        if (Platform.isAndroid) {
          downloadsPath = '/storage/emulated/0/Download';
        } else {
          final directory = await getApplicationDocumentsDirectory();
          downloadsPath = directory.path;
        }

        final file = File('$downloadsPath/$fileName');
        await file.writeAsString(jsonString);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '✅ Data berhasil di-export!\n📂 Lokasi: Download/$fileName',
              ),
              backgroundColor: const Color(0xFF19D600),
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error export: $e'),
            backgroundColor: const Color(0xFFEF4444),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void _importData() async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        title: const Text(
          'Konfirmasi Import',
          style: TextStyle(color: const Color(0xFFFFFFFF)),
        ),
        content: const Text(
          'Import data akan MENGHAPUS SEMUA DATA yang ada saat ini dan menggantinya dengan data dari file backup.\n\n'
          'Pastikan kamu sudah export data terbaru sebelum melanjutkan!\n\n'
          'Lanjutkan import?',
          style: TextStyle(color: const Color(0xFFA1A1A6), height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Batal',
              style: TextStyle(color: const Color(0xFFA1A1A6)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Ya, Import',
              style: TextStyle(color: Color(0xFFEF4444)),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => isLoading = true);

    try {
      // Pick file
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result == null || result.files.single.path == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('File tidak dipilih'),
              backgroundColor: Color(0xFFEF4444),
            ),
          );
        }
        return;
      }

      // Read file
      final file = File(result.files.single.path!);
      final jsonString = await file.readAsString();
      final data = jsonDecode(jsonString);

      // Validate data
      if (!data.containsKey('version') || !data.containsKey('wallets')) {
        throw Exception('Format file backup tidak valid');
      }

      // Import data
      await DatabaseService.importAllData(data);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Data berhasil di-import! Aplikasi akan restart.'),
            backgroundColor: Color(0xFF19D600),
            duration: Duration(seconds: 2),
          ),
        );

        // Wait a bit then pop back to let the app refresh
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error import: $e'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }
}
