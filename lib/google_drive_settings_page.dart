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
            content: Text('Successfully connected to Google Drive'),
            backgroundColor: Color(0xFF19D600),
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to connect to Google Drive'),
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
        backgroundColor: const Color(0xFF212121),
        title: const Text('Disconnect Google Drive?'),
        content: const Text('You will no longer receive automatic backups.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Disconnect', style: TextStyle(color: Color(0xFFEF4444))),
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
            content: Text('Disconnected from Google Drive'),
          ),
        );
      }
    }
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
            content: Text('Backup successful'),
            backgroundColor: Color(0xFF19D600),
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Backup failed'),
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
        backgroundColor: const Color(0xFF212121),
        title: const Text('Restore from Google Drive?'),
        content: const Text('This will replace all current data with the backup. This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restore', style: TextStyle(color: Color(0xFFEF4444))),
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
              content: Text('Restore successful. Please restart the app.'),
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
              content: Text('Restore failed. No backup found or error occurred.'),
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
      backgroundColor: const Color(0xFF0B0B0B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0B0B),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: const Color(0xFFFFFFFF)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Google Drive Sync',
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
                      color: const Color(0xFF212121),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          _isSignedIn ? Icons.cloud_done : Icons.cloud_off,
                          size: 64,
                          color: _isSignedIn ? const Color(0xFF19D600) : const Color(0xFFB9B9B9),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _isSignedIn ? 'Connected' : 'Not Connected',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: _isSignedIn ? const Color(0xFF19D600) : const Color(0xFFB9B9B9),
                          ),
                        ),
                        if (_userEmail != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _userEmail!,
                            style: TextStyle(
                              fontSize: 14,
                              color: const Color(0xFFB9B9B9),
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
                              label: const Text('Connect to Google Drive'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFAFCBEE),
                                foregroundColor: const Color(0xFF0B0B0B),
                                padding: const EdgeInsets.symmetric(vertical: 16)),
                            ),
                          )
                        else
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _signOut,
                              icon: const Icon(Icons.logout),
                              label: const Text('Disconnect'),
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
                        color: const Color(0xFF212121),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.access_time, color: const Color(0xFFB9B9B9)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Last Backup',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: const Color(0xFFB9B9B9),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _lastBackupTime != null
                                      ? DateFormat('dd MMM yyyy, HH:mm').format(_lastBackupTime!)
                                      : 'No backup yet',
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

                    // Backup Now Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _backupNow,
                        icon: const Icon(Icons.backup),
                        label: const Text('Backup Now'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF212121),
                          foregroundColor: const Color(0xFFAFCBEE),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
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
                        label: const Text('Restore from Backup'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF212121),
                          foregroundColor: const Color(0xFF19D600),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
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
                        borderRadius: BorderRadius.circular(12),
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
                              'Your data is automatically backed up to Google Drive after every transaction. You can manually backup or restore anytime.',
                              style: TextStyle(
                                fontSize: 13,
                                color: const Color(0xFFB9B9B9),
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
