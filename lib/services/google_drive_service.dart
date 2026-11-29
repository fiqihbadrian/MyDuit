import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:convert';
import 'database_service.dart';

class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _client.send(request..headers.addAll(_headers));
  }
}

class GoogleDriveService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      drive.DriveApi.driveFileScope,
    ],
  );

  static GoogleSignInAccount? _currentUser;
  static drive.DriveApi? _driveApi;

  // Initialize Google Sign-In
  static Future<bool> initialize() async {
    try {
      _googleSignIn.onCurrentUserChanged.listen((GoogleSignInAccount? account) {
        _currentUser = account;
      });
      
      await _googleSignIn.signInSilently();
      return _currentUser != null;
    } catch (e) {
      print('Error initializing Google Sign-In: $e');
      return false;
    }
  }

  // Sign in to Google
  static Future<bool> signIn() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) return false;
      
      _currentUser = account;
      final authHeaders = await account.authHeaders;
      final authenticateClient = GoogleAuthClient(authHeaders);
      _driveApi = drive.DriveApi(authenticateClient);
      
      return true;
    } catch (e) {
      print('Error signing in: $e');
      return false;
    }
  }

  // Sign out from Google
  static Future<void> signOut() async {
    await _googleSignIn.signOut();
    _currentUser = null;
    _driveApi = null;
  }

  // Check if user is signed in
  static bool isSignedIn() {
    return _currentUser != null;
  }

  // Get current user email
  static String? getUserEmail() {
    return _currentUser?.email;
  }

  // Backup data to Google Drive
  static Future<bool> backupToGoogleDrive() async {
    if (_driveApi == null) {
      print('Drive API not initialized');
      return false;
    }

    try {
      // Export database
      final data = DatabaseService.exportData();
      final jsonData = jsonEncode(data);
      
      // Create temp file
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/myduit_backup.json');
      await file.writeAsString(jsonData);

      // Check if backup file already exists
      final existingFiles = await _driveApi!.files.list(
        q: "name='myduit_backup.json' and trashed=false",
        spaces: 'drive',
      );

      drive.File driveFile = drive.File();
      driveFile.name = 'myduit_backup.json';
      driveFile.description = 'MyDuit App Backup - ${DateTime.now()}';
      driveFile.mimeType = 'application/json';

      final media = drive.Media(file.openRead(), file.lengthSync());

      if (existingFiles.files != null && existingFiles.files!.isNotEmpty) {
        // Update existing file
        await _driveApi!.files.update(
          driveFile,
          existingFiles.files!.first.id!,
          uploadMedia: media,
        );
      } else {
        // Create new file
        await _driveApi!.files.create(
          driveFile,
          uploadMedia: media,
        );
      }

      // Clean up temp file
      await file.delete();
      
      print('Backup successful');
      return true;
    } catch (e) {
      print('Error backing up to Google Drive: $e');
      return false;
    }
  }

  // Restore data from Google Drive
  static Future<bool> restoreFromGoogleDrive() async {
    if (_driveApi == null) {
      print('Drive API not initialized');
      return false;
    }

    try {
      // Find backup file
      final files = await _driveApi!.files.list(
        q: "name='myduit_backup.json' and trashed=false",
        spaces: 'drive',
        orderBy: 'modifiedTime desc',
      );

      if (files.files == null || files.files!.isEmpty) {
        print('No backup found');
        return false;
      }

      final fileId = files.files!.first.id!;
      
      // Download file
      final drive.Media? media = await _driveApi!.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media?;

      if (media == null) {
        print('Failed to download backup');
        return false;
      }

      // Read file content
      final List<int> dataStore = [];
      await for (var data in media.stream) {
        dataStore.addAll(data);
      }

      final jsonData = utf8.decode(dataStore);
      final data = jsonDecode(jsonData);

      // Import data
      await DatabaseService.importData(data);
      
      print('Restore successful');
      return true;
    } catch (e) {
      print('Error restoring from Google Drive: $e');
      return false;
    }
  }

  // Get last backup time
  static Future<DateTime?> getLastBackupTime() async {
    if (_driveApi == null) return null;

    try {
      final files = await _driveApi!.files.list(
        q: "name='myduit_backup.json' and trashed=false",
        spaces: 'drive',
        orderBy: 'modifiedTime desc',
        $fields: 'files(modifiedTime)',
      );

      if (files.files == null || files.files!.isEmpty) {
        return null;
      }

      return files.files!.first.modifiedTime;
    } catch (e) {
      print('Error getting last backup time: $e');
      return null;
    }
  }

  // Auto backup (call this after every transaction)
  static Future<void> autoBackup() async {
    if (!isSignedIn()) return;
    
    try {
      await backupToGoogleDrive();
    } catch (e) {
      print('Auto backup failed: $e');
    }
  }
}
