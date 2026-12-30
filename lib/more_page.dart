import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';
import 'services/database_service.dart';
import 'services/language_service.dart';
import 'services/app_strings.dart';
import 'services/google_drive_service.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'manage_categories_page.dart';
import 'theme/sanity_theme.dart';
import 'edit_profile_page.dart';
import 'export_import_page.dart';
import 'export_excel_page.dart';
import 'help_support_page.dart';
import 'about_page.dart';
import 'privacy_policy_page.dart';
import 'terms_page.dart';
import 'language_picker_page.dart';
import 'google_drive_settings_page.dart';
import 'security_settings_page.dart';
import 'notif_pending_page.dart';
import 'services/notification_service.dart';
import 'services/shared_sync.dart';
import 'services/sync_config.dart';

class MorePage extends StatefulWidget {
  const MorePage({super.key});

  @override
  State<MorePage> createState() => _MorePageState();
}

class _MorePageState extends State<MorePage> {
  Map<String, dynamic> profile = {};
  bool _isGoogleDriveConnected = false;
  String? _googleDriveEmail;
  int _pendingCount = 0;
  bool _googleLinked = false;
  String _googleEmail = '';
  bool _awaitingGoogleLink = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _checkGoogleDriveStatus();
    _loadPendingCount();
    _googleLinked = SharedSync.isGoogleLinked;
    _googleEmail = SharedSync.accountEmail;
    SharedSync.linkedGoogle.addListener(_onSharedAccountChanged);
    SharedSync.signedIn.addListener(_onSharedAccountChanged);
    if (SyncConfig.isConfigured) {
      SharedSync.ensureReady().then((_) {
        if (mounted) _onSharedAccountChanged();
      });
    }
  }

  @override
  void dispose() {
    SharedSync.linkedGoogle.removeListener(_onSharedAccountChanged);
    SharedSync.signedIn.removeListener(_onSharedAccountChanged);
    super.dispose();
  }

  void _onSharedAccountChanged() {
    if (!mounted) return;
    final linked = SharedSync.isGoogleLinked;
    final was = _googleLinked;
    setState(() {
      _googleLinked = linked;
      _googleEmail = SharedSync.accountEmail;
    });
    if (linked && !was) {
      // Baru selesai dari popup Google — data akun itu sudah ditarik otomatis.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.googleSyncedOk)),
      );
      if (_awaitingGoogleLink) {
        _awaitingGoogleLink = false;
        _connectDriveAfterGoogleLink();
      }
    }
  }

  Future<void> _connectDriveAfterGoogleLink() async {
    if (!GoogleDriveService.isSignedIn()) {
      await GoogleDriveService.signIn();
      if (mounted) _checkGoogleDriveStatus();
    }
    if (!mounted) return;
    if (GoogleDriveService.isSignedIn()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Semua data tersinkron ke Google Drive')),
      );
    }
  }

  void _loadPendingCount() {
    setState(() => _pendingCount = NotificationService.pendingCount());
  }

  void _loadProfile() {
    setState(() {
      profile = DatabaseService.getProfile();
    });
  }

  Future<void> _checkGoogleDriveStatus() async {
    await GoogleDriveService.initialize();
    final isConnected = GoogleDriveService.isSignedIn();
    final email = GoogleDriveService.getUserEmail();
    
    setState(() {
      _isGoogleDriveConnected = isConnected;
      _googleDriveEmail = email;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SanityColors.canvas,
      appBar: AppBar(
        title: Text(AppStrings.more, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 100),
        child: Column(
          children: [
            const SizedBox(height: 16),
            
            // Profile Card
            _buildProfileCard(),
            
            const SizedBox(height: 24),
            
            // Account Section
            _buildSectionTitle('Account'),
            _buildMenuItem(Icons.person_outline, AppStrings.editProfile, () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const EditProfilePage()),
              );
              if (result == true) {
                _loadProfile();
              }
            }),
            _buildMenuItem(Icons.lock_outline, 'Security', () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SecuritySettingsPage()),
              );
            }),
            if (SyncConfig.isConfigured) _buildGoogleAccountMenuItem(),
            _buildGoogleDriveMenuItem(),
            
            const SizedBox(height: 24),
            
            // Preferences Section
            _buildSectionTitle(AppStrings.settings),
            _buildMenuItem(Icons.category_outlined, 'Kelola Kategori', () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ManageCategoriesPage()),
              );
            }),
            _buildMenuItem(
              Icons.notifications_outlined,
              AppStrings.notifications,
              () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const NotifPendingPage()),
                );
                _loadPendingCount();
              },
              trailing: _pendingCount == 0 ? null : '$_pendingCount tertunda',
            ),
            _buildMenuItem(Icons.language, AppStrings.language, () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LanguagePickerPage()),
              );
              if (result == true) {
                // Language changed, rebuild the entire app
                setState(() {});
                if (mounted) {
                  // Show snackbar
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(LanguageService.isEnglish ? 'Language changed to English' : 'Bahasa diubah ke Indonesia'),
                      backgroundColor: const Color(0xFF19D600),
                    ),
                  );
                }
              }
            }, trailing: LanguageService.isEnglish ? 'English' : 'Indonesia'),
            _buildMenuItem(Icons.money, AppStrings.currency, () {}, trailing: 'IDR'),
            _buildMenuItem(Icons.palette_outlined, AppStrings.theme, () {}, trailing: 'Dark'),
            
            const SizedBox(height: 24),
            
            // About Section
            _buildSectionTitle(AppStrings.about),
            _buildMenuItem(Icons.table_view_outlined, AppStrings.exportExcel, () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ExportExcelPage()),
              );
            }),
            _buildMenuItem(Icons.import_export, AppStrings.exportImportData, () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ExportImportPage()),
              ).then((_) => _loadProfile());
            }),
            _buildMenuItem(Icons.help_outline, AppStrings.helpSupport, () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HelpSupportPage()),
              );
            }),
            _buildMenuItem(Icons.info_outline, AppStrings.aboutApp, () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AboutPage()),
              );
            }, trailing: 'v1.0.9'),
            _buildMenuItem(Icons.privacy_tip_outlined, AppStrings.privacyPolicy, () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PrivacyPolicyPage()),
              );
            }),
            _buildMenuItem(Icons.description_outlined, AppStrings.termsConditions, () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const TermsPage()),
              );
            }),
            
            const SizedBox(height: 32),
            
            // Reset Section
            _buildSectionTitle('Danger Zone'),
            _buildMenuItem(
              Icons.refresh,
              'Reset Semua Data',
              () => _showResetDialog(),
              trailing: null,
            ),
            
            const SizedBox(height: 32),
            
            // Logout Button
            _buildLogoutButton(),
            
            const SizedBox(height: 32),
            
            // Footer
            Center(
              child: Column(
                children: [
                  Text(
                    'MyUang',
                    style: TextStyle(
                      color: const Color(0xFFA1A1A6),
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Versi 1.0.9',
                    style: TextStyle(
                      color: const Color(0xFF8E8E93),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Aplikasi buatan Fiqih Badrian',
                    style: TextStyle(
                      color: const Color(0xFFA1A1A6),
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'fiqihbadrian.dev',
                    style: TextStyle(
                      color: Color(0xFFAFCBEE),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard() {
    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const EditProfilePage()),
        );
        if (result == true) {
          _loadProfile();
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            // Avatar
            Stack(
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: profile['photoPath'] == null
                        ? LinearGradient(
                            colors: [
                              const Color(0xFFAFCBEE).withOpacity(0.3),
                              const Color(0xFFAFCBEE).withOpacity(0.1),
                            ],
                          )
                        : null,
                    image: profile['photoPath'] != null
                        ? DecorationImage(
                            image: FileImage(File(profile['photoPath'])),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: profile['photoPath'] == null
                      ? const Icon(
                          Icons.person,
                          size: 40,
                          color: Color(0xFFAFCBEE),
                        )
                      : null,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFAFCBEE),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF1C1C1E),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.edit,
                      size: 14,
                      color: const Color(0xFFFFFFFF),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),
            
            // User Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile['name'] ?? 'Pengguna MyUang',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFFFFFFF),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    profile['email'] ?? 'user@myduit.app',
                    style: TextStyle(
                      fontSize: 14,
                      color: const Color(0xFFA1A1A6),
                    ),
                  ),
                ],
              ),
            ),
            
            // Edit Icon
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFAFCBEE).withOpacity(0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.edit,
                size: 20,
                color: Color(0xFFAFCBEE),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: const Color(0xFFA1A1A6),
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String title, VoidCallback onTap, {String? trailing}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFAFCBEE).withOpacity(0.2),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: const Color(0xFFAFCBEE), size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: const Color(0xFFFFFFFF),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (trailing != null) ...[
              Text(
                trailing,
                style: TextStyle(
                  fontSize: 14,
                  color: const Color(0xFFA1A1A6),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Icon(
              Icons.chevron_right,
              color: const Color(0xFF8E8E93),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------- akun Google (opsional)

  Widget _buildGoogleAccountMenuItem() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        onTap: _handleGoogleAccountTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFAFCBEE).withOpacity(0.2),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.alternate_email,
              color: Color(0xFFAFCBEE), size: 20),
        ),
        title: Text(
          AppStrings.googleAccount,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFFFFFFFF),
          ),
        ),
        subtitle: Text(
          _googleLinked && _googleEmail.isNotEmpty
              ? _googleEmail
              : AppStrings.googleAccountHint,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, color: Color(0xFFA1A1A6)),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_googleLinked)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF19D600).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  AppStrings.googleConnected,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF19D600),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: Color(0xFF8E8E93), size: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _handleGoogleAccountTap() async {
    if (_googleLinked) {
      await _showAccountDialog();
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        title: Text(
          AppStrings.googleConnectTitle,
          style: const TextStyle(
              color: Color(0xFFFFFFFF),
              fontSize: 17,
              fontWeight: FontWeight.bold),
        ),
        content: Text(
          AppStrings.googleConnectBody,
          style: const TextStyle(color: Color(0xFFA1A1A6), fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppStrings.cancel,
                style: const TextStyle(color: Color(0xFFA1A1A6))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFAFCBEE),
              foregroundColor: const Color(0xFF000000),
            ),
            child: Text(
              AppStrings.googleConnectButton,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;

    _awaitingGoogleLink = true;
    try {
      await SharedSync.connectGoogle();
      // Popup Google terbuka; hasilnya masuk lewat deep link dan
      // _onSharedAccountChanged (data langsung ditarik di _remember).
    } catch (e) {
      _awaitingGoogleLink = false;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e is SharedSyncException
              ? e.message
              : AppStrings.googleConnectFailed)));
    }
  }

  Future<void> _showAccountDialog() async {
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        title: Text(
          _googleEmail.isEmpty ? AppStrings.googleAccount : _googleEmail,
          style: const TextStyle(
              color: Color(0xFFFFFFFF),
              fontSize: 15,
              fontWeight: FontWeight.bold),
        ),
        content: Text(
          SharedSync.accountName,
          style: const TextStyle(color: Color(0xFFA1A1A6), fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'out'),
            child: Text(AppStrings.googleDisconnect,
                style: const TextStyle(color: Color(0xFFEF4444))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'cancel'),
            child: Text(AppStrings.cancel,
                style: const TextStyle(color: Color(0xFFA1A1A6))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, 'sync'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFAFCBEE),
              foregroundColor: const Color(0xFF000000),
            ),
            child: Text(AppStrings.googleSyncNow,
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (action == 'sync') {
      try {
        await SharedSync.ensureReady();
        await SharedSync.syncOrThrow();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppStrings.googleSyncedOk)),
          );
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e is SharedSyncException
                ? e.message
                : AppStrings.sharedSyncFailed)));
      }
    } else if (action == 'out') {
      await SharedSync.disconnectGoogle();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.googleDisconnected)),
        );
      }
    }
  }

  Widget _buildGoogleDriveMenuItem() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const GoogleDriveSettingsPage()),
          );
          if (result == true) {
            _checkGoogleDriveStatus();
            _loadProfile();
          }
        },
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFAFCBEE).withOpacity(0.2),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(Icons.cloud, color: const Color(0xFFAFCBEE), size: 20),
        ),
        title: const Text(
          'Google Drive Sync',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: const Color(0xFFFFFFFF),
          ),
        ),
        subtitle: Text(
          _isGoogleDriveConnected && _googleDriveEmail != null
              ? _googleDriveEmail!
              : 'Sinkron otomatis: profil, dompet, transaksi, tabungan',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFFA1A1A6),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isGoogleDriveConnected) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF19D600).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'Connected',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF19D600),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Icon(
              Icons.chevron_right,
              color: const Color(0xFF8E8E93),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoutButton() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFEF4444).withOpacity(0.3),
          width: 1,
        ),
      ),
      child: ListTile(
        onTap: () {
          // Show logout confirmation dialog
          _showLogoutDialog();
        },
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFEF4444).withOpacity(0.2),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.logout, color: Color(0xFFEF4444), size: 20),
        ),
        title: Text(
          'Keluar',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFFEF4444),
          ),
        ),
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Keluar dari MyUang?'),
        content: const Text('Apakah kamu yakin ingin keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppStrings.cancel,
              style: TextStyle(color: const Color(0xFFA1A1A6)),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Handle logout
            },
            child: Text(
              'Keluar',
              style: TextStyle(color: Color(0xFFEF4444)),
            ),
          ),
        ],
      ),
    );
  }

  void _showResetDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Reset Semua Data?', style: TextStyle(color: const Color(0xFFFFFFFF))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Semua transaksi akan dihapus dan wallet akan direset ke kondisi awal (balance 0).',
              style: TextStyle(color: const Color(0xFFA1A1A6)),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Color(0xFFF59E0B), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tindakan ini tidak dapat dibatalkan!',
                      style: TextStyle(color: const Color(0xFFA1A1A6), fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Apakah kamu ingin export data sebagai backup sebelum reset?',
              style: TextStyle(color: const Color(0xFFA1A1A6), fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppStrings.cancel,
              style: TextStyle(color: const Color(0xFFA1A1A6)),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              // Continue without export - show final confirmation
              _showFinalResetConfirmation(exportFirst: false);
            },
            child: const Text(
              'Lanjut Tanpa Export',
              style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              // Export first then reset
              await _exportBeforeReset();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFAFCBEE)),
            child: const Text(
              'Export',
              style: TextStyle(color: const Color(0xFF000000), fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _showFinalResetConfirmation({required bool exportFirst}) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Konfirmasi Terakhir', style: TextStyle(color: const Color(0xFFFFFFFF))),
        content: Text(
          exportFirst
              ? 'Data sudah di-export. Lanjutkan reset semua data?'
              : 'Yakin ingin reset semua data tanpa backup?',
          style: const TextStyle(color: const Color(0xFFA1A1A6)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Batal',
              style: TextStyle(color: const Color(0xFFA1A1A6)),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _resetAllData();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('✓ Semua data berhasil direset'),
                    backgroundColor: Color(0xFF19D600),
                  ),
                );
              }
            },
            child: const Text(
              'Reset Sekarang',
              style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportBeforeReset() async {
    try {
      // Get all data from database
      final data = {
        'profile': DatabaseService.getProfile(),
        'wallets': DatabaseService.getWallets(),
        'transactions': DatabaseService.getTransactions(),
        'categories': DatabaseService.getCategories(),
        'goals': DatabaseService.getGoals(),
        'exportDate': DateTime.now().toIso8601String(),
        'version': '1.0.3',
      };

      // Convert to JSON
      final jsonString = jsonEncode(data);
      final fileName = 'myuang_backup_before_reset_${DateTime.now().millisecondsSinceEpoch}.json';

      // Save to Downloads folder
      String downloadsPath = '/storage/emulated/0/Download';
      final file = File('$downloadsPath/$fileName');
      await file.writeAsString(jsonString);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Backup berhasil!\n📂 Download/$fileName'),
            backgroundColor: const Color(0xFF19D600),
            duration: const Duration(seconds: 3),
          ),
        );

        // Show final confirmation
        await Future.delayed(const Duration(milliseconds: 500));
        _showFinalResetConfirmation(exportFirst: true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error export: $e'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    }
  }

  Future<void> _resetAllData() async {
    // Clear all boxes
    await Hive.box('transactions').clear();
    await Hive.box('wallets').clear();
    
    // Reinitialize default wallets with 0 balance
    final wallets = Hive.box('wallets');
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
}
