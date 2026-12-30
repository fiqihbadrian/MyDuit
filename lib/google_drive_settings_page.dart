import 'package:flutter/material.dart';
import 'services/google_drive_service.dart';
import 'package:intl/intl.dart';

class GoogleDriveSettingsPage extends StatefulWidget {
  const GoogleDriveSettingsPage({super.key});

  @override
  State<GoogleDriveSettingsPage> createState() => _GoogleDriveSettingsPageState();
}

class _GoogleDriveSettingsPageState extends State<GoogleDriveSettingsPage> {
  bool _isSignedIn = false;
  String? _userEmail;
  DateTime? _lastBackupTime;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkSignInStatus();
  }

  Future<void> _checkSignInStatus() async {
    setState(() => _isLoading = true);
    
    await GoogleDriveService.initialize();
    final isSignedIn = GoogleDriveService.isSignedIn();
    final email = GoogleDriveService.getUserEmail();
    
    if (isSignedIn) {
      final lastBackup = await GoogleDriveService.getLastBackupTime();
      setState(() {
        _isSignedIn = true;
        _userEmail = email;
        _lastBackupTime = lastBackup;
      });
    }
    
    setState(() => _isLoading = false);
  }

  Future<void> _signIn() async {
    setState(() => _isLoading = true);
    
    final success = await GoogleDriveService.signIn();
    
    if (success) {
      final email = GoogleDriveService.getUserEmail();
      final lastBackup = await GoogleDriveService.getLastBackupTime();
      
      setState(() {
        _isSignedIn = true;
        _userEmail = email;
        _lastBackupTime = lastBackup;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Google Drive terhubung & semua data tersinkron'),
            backgroundColor: Color(0xFF19D600),
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal menghubungkan Google Drive'),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
      }
    }
    
    setState(() => _isLoading = false);
  }

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        title: const Text('Putuskan Google Drive?'),
        content: const Text('Data tidak lagi disinkronkan otomatis ke Google Drive.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Putuskan', style: TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      
      await GoogleDriveService.signOut();
      
      setState(() {
        _isSignedIn = false;
        _userEmail = null;
        _lastBackupTime = null;
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Google Drive diputuskan'),
          ),
        );
      }
    }
  }

  Future<void> _syncNow() async {
    setState(() => _isLoading = true);
    try {
      await GoogleDriveService.onSignedInSync();
      final lastBackup = await GoogleDriveService.getLastBackupTime();
      if (mounted) {
        setState(() => _lastBackupTime = lastBackup);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Semua data sudah disinkronkan'),
            backgroundColor: Color(0xFF19D600),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sinkron gagal. Coba lagi.'),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
      }
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _backupNow() async {
    setState(() => _isLoading = true);
    
    final success = await GoogleDriveService.backupToGoogleDrive();
    
    if (success) {
      final lastBackup = await GoogleDriveService.getLastBackupTime();
      setState(() {
        _lastBackupTime = lastBackup;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cadangan berhasil dibuat'),
            backgroundColor: Color(0xFF19D600),
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cadangan gagal dibuat'),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
      }
    }
    
    setState(() => _isLoading = false);
  }

  Future<void> _restoreNow() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        title: const Text('Pulihkan dari Google Drive?'),
        content: const Text('Semua data di HP ini akan diganti dengan isi cadangan Google Drive. Tindakan ini tidak bisa dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Pulihkan', style: TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      
      final success = await GoogleDriveService.restoreFromGoogleDrive();
      
      if (success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Data berhasil dipulihkan. Tutup lalu buka lagi aplikasi agar semua tampilan diperbarui.'),
              backgroundColor: Color(0xFF19D600),
              duration: Duration(seconds: 3),
            ),
          );
          Navigator.pop(context, true); // Return to More page with refresh signal
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gagal memulihkan. Belum ada cadangan atau terjadi kesalahan.'),
              backgroundColor: Color(0xFFEF4444),
            ),
          );
        }
      }
      
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        backgroundColor: const Color(0xFF000000),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: const Color(0xFFFFFFFF)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Sinkron Google Drive',
          style: TextStyle(color: const Color(0xFFFFFFFF)),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFAFCBEE)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Connection Status Card
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C1C1E),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          _isSignedIn ? Icons.cloud_done : Icons.cloud_off,
                          size: 64,
                          color: _isSignedIn ? const Color(0xFF19D600) : const Color(0xFFA1A1A6),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _isSignedIn ? 'Terhubung' : 'Belum terhubung',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: _isSignedIn ? const Color(0xFF19D600) : const Color(0xFFA1A1A6),
                          ),
                        ),
                        if (_userEmail != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _userEmail!,
                            style: TextStyle(
                              fontSize: 14,
                              color: const Color(0xFFA1A1A6),
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        if (!_isSignedIn)
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _signIn,
                              icon: const Icon(Icons.login),
                              label: const Text('Hubungkan Google Drive'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFAFCBEE),
                                foregroundColor: const Color(0xFF000000),
                                padding: const EdgeInsets.symmetric(vertical: 16)),
                            ),
                          )
                        else
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _signOut,
                              icon: const Icon(Icons.logout),
                              label: const Text('Putuskan'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFEF4444),
                                side: const BorderSide(color: Color(0xFFEF4444)),
                                padding: const EdgeInsets.symmetric(vertical: 16)),
                            ),
                          ),
                      ],
                    ),
                  ),

                  if (_isSignedIn) ...[
                    const SizedBox(height: 24),

                    // Last Backup Info
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1C1C1E),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.access_time, color: const Color(0xFFA1A1A6)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Cadangan terakhir',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: const Color(0xFFA1A1A6),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _lastBackupTime != null
                                      ? DateFormat('dd MMM yyyy, HH:mm').format(_lastBackupTime!)
                                      : 'Belum ada cadangan',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFFFFFFFF),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Sync Now Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _syncNow,
                        icon: const Icon(Icons.sync),
                        label: const Text('Sinkronkan sekarang'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFAFCBEE),
                          foregroundColor: const Color(0xFF000000),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          )),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Backup Now Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _backupNow,
                        icon: const Icon(Icons.backup),
                        label: const Text('Cadangkan sekarang'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1C1C1E),
                          foregroundColor: const Color(0xFFAFCBEE),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: const BorderSide(color: Color(0xFFAFCBEE)),
                          )),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Restore Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _restoreNow,
                        icon: const Icon(Icons.restore),
                        label: const Text('Pulihkan dari cadangan'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1C1C1E),
                          foregroundColor: const Color(0xFF19D600),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: const BorderSide(color: Color(0xFF19D600)),
                          )),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Info Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFFAFCBEE).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFAFCBEE).withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: const Color(0xFFAFCBEE),
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Semua data otomatis tersinkron ke Google Drive setiap kali berubah: profil (nama, email, telepon), dompet, kategori, pemasukan & pengeluaran, target tabungan, anggaran, rencana mingguan, Tabungan Bareng, dan pengaturan aplikasi. PIN & pertanyaan keamanan tidak pernah diunggah.',
                              style: TextStyle(
                                fontSize: 13,
                                color: const Color(0xFFA1A1A6),
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
