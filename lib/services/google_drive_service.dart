import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cloud_sync_hook.dart';
import 'database_service.dart';
import 'language_service.dart';
import 'app_version.dart';

class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _client.send(request..headers.addAll(_headers));
  }
}

class _RemoteBackup {
  final Map<String, dynamic> payload;
  final DateTime? modified;
  _RemoteBackup(this.payload, this.modified);
}

/// Backup & sinkronisasi SEMUA data aplikasi ke Google Drive.
///
/// Yang ikut tersimpan: profil (nama, email, telepon), dompet, kategori,
/// transaksi (pemasukan/pengeluaran/transfer), target tabungan, anggaran,
/// rencana mingguan (termasuk auto-sisih), Tabungan Bareng, dan preferensi
/// non-rahasia (bahasa, warna dompet). PIN & pertanyaan keamanan tidak
/// pernah diunggah.
///
/// Setiap perubahan data otomatis diunggah (dengan jeda sebentar), dan saat
/// aplikasi dibuka / akun dihubungkan data ditarik dari Drive.
class GoogleDriveService {
  static const String _fileName = 'myduit_backup.json';
  static const String _lastSyncKey = 'gdrive_last_sync';
  static const String _dirtyKey = 'gdrive_dirty';

  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [drive.DriveApi.driveFileScope],
  );

  static GoogleSignInAccount? _currentUser;
  static drive.DriveApi? _driveApi;
  static Future<bool>? _initFuture;
  static bool _listening = false;
  static bool _dirty = false;
  static bool _uploading = false;
  static Timer? _debounce;

  // ------------------------------------------------------------- init

  static void _registerHook() {
    CloudSyncHook.onDirty = () {
      autoBackup();
    };
  }

  /// Siapkan Google Sign-In (tanpa membuka popup) dan pasang hook auto-sync.
  static Future<bool> initialize({bool prefetch = false}) {
    _registerHook();
    return _initFuture ??= _doInitialize(prefetch);
  }

  static Future<bool> _doInitialize(bool prefetch) async {
    try {
      if (!_listening) {
        _listening = true;
        _googleSignIn.onCurrentUserChanged.listen((
          GoogleSignInAccount? account,
        ) {
          _currentUser = account;
          if (account != null) {
            unawaited(_attach(account));
          } else {
            _driveApi = null;
          }
        });
      }

      await _googleSignIn.signInSilently();
      final account = _currentUser ?? _googleSignIn.currentUser;
      if (account == null) return false;
      _currentUser = account;
      await _attach(account);

      if (prefetch) {
        try {
          await syncOnStart().timeout(const Duration(seconds: 8));
        } catch (_) {}
      }
      return true;
    } catch (e) {
      print('Error initializing Google Sign-In: $e');
      return false;
    }
  }

  static Future<void> _attach(GoogleSignInAccount account) async {
    try {
      final authHeaders = await account.authHeaders;
      _driveApi = drive.DriveApi(GoogleAuthClient(authHeaders));
    } catch (e) {
      print('Error attaching Google Drive auth: $e');
      _driveApi = null;
    }
  }

  static Future<bool> _driveReady() async {
    if (_driveApi != null) return true;
    var account = _currentUser ?? _googleSignIn.currentUser;
    if (account == null) {
      try {
        account = await _googleSignIn.signInSilently();
      } catch (_) {
        account = null;
      }
    }
    if (account == null) return false;
    _currentUser = account;
    await _attach(account);
    return _driveApi != null;
  }

  // --------------------------------------------------------- akun

  /// Hubungkan Google lalu langsung sinkronkan dua arah:
  /// pulihkan data akun kalau HP masih kosong, atau gabungkan kalau sudah ada
  /// data lokal, lalu unggah hasilnya.
  static Future<bool> signIn() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) return false;

      _currentUser = account;
      await _attach(account);
      _registerHook();
      await _seedProfileFromGoogle(account);

      try {
        await onSignedInSync().timeout(const Duration(seconds: 20));
      } catch (e) {
        print('Post sign-in sync failed: $e');
      }
      return true;
    } catch (e) {
      print('Error signing in: $e');
      return false;
    }
  }

  static Future<void> _seedProfileFromGoogle(
    GoogleSignInAccount account,
  ) async {
    final profile = DatabaseService.getProfile();
    final name = (profile['name'] ?? '').toString().trim().toLowerCase();
    final email = (profile['email'] ?? '').toString().trim();
    var changed = false;
    if ((name.isEmpty || name == 'john doe') &&
        (account.displayName ?? '').trim().isNotEmpty) {
      profile['name'] = account.displayName!.trim();
      changed = true;
    }
    if ((email.isEmpty || email == 'john.doe@email.com') &&
        (account.email).trim().isNotEmpty) {
      profile['email'] = account.email.trim();
      changed = true;
    }
    if (changed) await DatabaseService.updateProfile(profile);
  }

  static Future<void> signOut() async {
    _debounce?.cancel();
    await _googleSignIn.signOut();
    _currentUser = null;
    _driveApi = null;
    _dirty = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lastSyncKey);
    await prefs.setBool(_dirtyKey, false);
  }

  static bool isSignedIn() => _currentUser != null;

  static String? getUserEmail() => _currentUser?.email;

  // --------------------------------------------------------- payload

  static bool _isSyncablePref(String key) {
    final k = key.toLowerCase();
    if (k.startsWith('gdrive_')) return false;
    if (k.contains('pin') ||
        k.contains('security') ||
        k.contains('biometric') ||
        k.contains('fingerprint')) {
      return false;
    }
    return true;
  }

  static dynamic _jsonSafe(dynamic value) {
    if (value is Map) {
      final out = <String, dynamic>{};
      value.forEach((k, v) => out[k.toString()] = _jsonSafe(v));
      return out;
    }
    if (value is Iterable) return value.map(_jsonSafe).toList();
    return value;
  }

  static Future<Map<String, dynamic>> _buildPayload() async {
    final data = DatabaseService.exportAllData();
    final prefs = await SharedPreferences.getInstance();
    final prefsMap = <String, dynamic>{};
    for (final key in prefs.getKeys()) {
      if (!_isSyncablePref(key)) continue;
      prefsMap[key] = prefs.get(key);
    }
    final now = DateTime.now().toUtc();
    return {
      'format': 'myduit_full_backup',
      'version': kAppVersion,
      'savedAt': now.toIso8601String(),
      'data': data,
      // Field lama tetap ditulis supaya versi aplikasi sebelumnya masih bisa
      // membaca backup ini (walau tanpa fitur baru).
      'profile': data['profile'],
      'wallets': data['wallets'],
      'categories': data['categories'],
      'transactions': data['transactions'],
      'goals': data['goals'],
      'budgets': data['budgets'],
      'prefs': prefsMap,
    };
  }

  static Map<String, dynamic> _extractData(Map<String, dynamic> payload) {
    final raw = payload['data'];
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return payload;
  }

  static Future<void> _applyPrefs(Map<String, dynamic> payload) async {
    final raw = payload['prefs'];
    if (raw is! Map) return;
    final prefs = await SharedPreferences.getInstance();
    for (final e in raw.entries) {
      final key = e.key.toString();
      if (!_isSyncablePref(key)) continue;
      final value = e.value;
      if (value is bool) {
        await prefs.setBool(key, value);
      } else if (value is int) {
        await prefs.setInt(key, value);
      } else if (value is double) {
        await prefs.setDouble(key, value);
      } else if (value is String) {
        await prefs.setString(key, value);
      } else if (value is List) {
        await prefs.setStringList(key, value.map((x) => x.toString()).toList());
      }
    }
    await LanguageService.init();
  }

  static Future<void> _markSynced(DateTime? remoteTime) async {
    final prefs = await SharedPreferences.getInstance();
    final t = (remoteTime ?? DateTime.now().toUtc()).toUtc();
    await prefs.setInt(_lastSyncKey, t.millisecondsSinceEpoch);
    await prefs.setBool(_dirtyKey, false);
    _dirty = false;
  }

  // --------------------------------------------------------- Drive I/O

  static Future<drive.File?> _findBackupFile() async {
    final api = _driveApi;
    if (api == null) return null;
    final files = await api.files.list(
      q: "name='$_fileName' and trashed=false",
      spaces: 'drive',
      orderBy: 'modifiedTime desc',
      $fields: 'files(id,name,modifiedTime)',
    );
    if (files.files == null || files.files!.isEmpty) return null;
    return files.files!.first;
  }

  static Future<_RemoteBackup?> _downloadBackup() async {
    final api = _driveApi;
    if (api == null) return null;
    final file = await _findBackupFile();
    if (file == null || file.id == null) return null;

    final media =
        await api.files.get(
              file.id!,
              downloadOptions: drive.DownloadOptions.fullMedia,
            )
            as drive.Media?;
    if (media == null) return null;

    final bytes = <int>[];
    await for (final chunk in media.stream) {
      bytes.addAll(chunk);
    }
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map) return null;
    return _RemoteBackup(
      Map<String, dynamic>.from(decoded),
      file.modifiedTime?.toUtc(),
    );
  }

  // --------------------------------------------------------- upload

  /// Backup semua data ke Google Drive (dipakai tombol manual & otomatis).
  static Future<bool> backupToGoogleDrive() async {
    if (!await _driveReady()) return false;
    if (_uploading) return false;
    _uploading = true;
    File? tempFile;
    try {
      final payload = await _buildPayload();
      final jsonData = jsonEncode(_jsonSafe(payload));

      final tempDir = await getTemporaryDirectory();
      tempFile = File('${tempDir.path}/$_fileName');
      await tempFile.writeAsString(jsonData);

      final api = _driveApi!;
      final existing = await _findBackupFile();

      final driveFile = drive.File()
        ..name = _fileName
        ..description =
            'MyDuit App Backup - ${DateTime.now().toUtc().toIso8601String()}'
        ..mimeType = 'application/json';

      final media = drive.Media(tempFile.openRead(), tempFile.lengthSync());
      drive.File result;
      if (existing != null && existing.id != null) {
        result = await api.files.update(
          driveFile,
          existing.id!,
          uploadMedia: media,
        );
      } else {
        result = await api.files.create(driveFile, uploadMedia: media);
      }
      await _markSynced(result.modifiedTime);
      return true;
    } catch (e) {
      print('Error backing up to Google Drive: $e');
      return false;
    } finally {
      _uploading = false;
      try {
        if (tempFile != null && await tempFile.exists()) {
          await tempFile.delete();
        }
      } catch (_) {}
    }
  }

  // --------------------------------------------------------- download

  static Future<bool> _restoreRemote(_RemoteBackup remote) async {
    final data = _extractData(remote.payload);
    await DatabaseService.importAllData(data);
    await _applyPrefs(remote.payload);
    await _markSynced(remote.modified);
    return true;
  }

  /// Pulihkan penuh dari Google Drive (menimpa data di HP dengan isi backup).
  static Future<bool> restoreFromGoogleDrive() async {
    if (!await _driveReady()) return false;
    try {
      final remote = await _downloadBackup();
      if (remote == null) {
        print('No backup found');
        return false;
      }
      return await _restoreRemote(remote);
    } catch (e) {
      print('Error restoring from Google Drive: $e');
      return false;
    }
  }

  static Future<bool> _mergeRemote(_RemoteBackup remote) async {
    final data = _extractData(remote.payload);
    await DatabaseService.mergeAllData(data);
    await _applyPrefs(remote.payload);
    return true;
  }

  // --------------------------------------------------------- sync flow

  /// Dipanggil tepat setelah user menekan "Hubungkan Google Drive".
  static Future<void> onSignedInSync() async {
    if (!await _driveReady()) return;
    try {
      final remote = await _downloadBackup();
      if (remote == null) {
        await backupToGoogleDrive();
        return;
      }
      final fresh = await DatabaseService.isFreshLocal();
      if (fresh) {
        await _restoreRemote(remote);
      } else {
        await _mergeRemote(remote);
        await backupToGoogleDrive();
      }
    } catch (e) {
      print('Post sign-in sync failed: $e');
    }
  }

  /// Dipanggil saat aplikasi dibuka (jika akun Google sudah terhubung).
  static Future<void> syncOnStart() async {
    if (!await _driveReady()) return;
    try {
      final remote = await _downloadBackup();
      if (remote == null) {
        // Belum ada backup di Drive: buat dari data lokal sekarang.
        await backupToGoogleDrive();
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final lastMs = prefs.getInt(_lastSyncKey) ?? 0;
      final dirty = _dirty || (prefs.getBool(_dirtyKey) ?? false);
      final remoteMs = remote.modified?.millisecondsSinceEpoch ?? 0;

      if (_dirty || dirty) {
        if (remoteMs > lastMs && lastMs > 0) {
          // Ada perubahan lokal + perubahan dari perangkat lain: gabungkan.
          await _mergeRemote(remote);
        }
        await backupToGoogleDrive();
        return;
      }

      if (lastMs == 0) {
        final fresh = await DatabaseService.isFreshLocal();
        if (fresh) {
          await _restoreRemote(remote);
        } else {
          // Versi lama belum punya penanda sinkron: gabungkan lalu unggah.
          await _mergeRemote(remote);
          await backupToGoogleDrive();
        }
        return;
      }

      if (remoteMs > lastMs) {
        // Perangkat lain lebih baru dan HP ini tidak punya perubahan tertunda.
        await _restoreRemote(remote);
      }
    } catch (e) {
      print('Auto sync on start failed: $e');
    }
  }

  /// Get last backup time.
  static Future<DateTime?> getLastBackupTime() async {
    if (!await _driveReady()) return null;
    try {
      final file = await _findBackupFile();
      return file?.modifiedTime;
    } catch (e) {
      print('Error getting last backup time: $e');
      return null;
    }
  }

  /// Auto backup (dipanggil setiap data lokal berubah).
  /// Diberi jeda supaya satu transaksi yang mengubah beberapa box hanya
  /// memicu satu unggahan.
  static Future<void> autoBackup() async {
    _registerHook();
    _dirty = true;
    unawaited(_persistDirtyFlag());
    if (_currentUser == null && _googleSignIn.currentUser == null) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () {
      unawaited(backupToGoogleDrive());
    });
  }

  static Future<void> _persistDirtyFlag() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_dirtyKey, true);
    } catch (_) {}
  }
}
