import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_strings.dart';
import 'shared_ledger.dart';
import 'sync_config.dart';

/// Error yang aman ditampilkan ke pengguna.
class SharedSyncException implements Exception {
  final String message;
  SharedSyncException(this.message);
  @override
  String toString() => message;
}

/// Jembatan ke server (Supabase) untuk fitur Tabungan Bareng.
///
/// Aturan mainnya:
///  - **HP dulu, server belakangan.** Semua tulis ke Hive lokal lalu masuk
///    antrean `dirty`; pengiriman dilakukan di belakang, berulang kali kalau
///    gagal (idempoten karena id baris dibuat di HP).
///  - **Identitas default: login anonim** (satu identitas per HP, diurus
///    otomatis) supaya fitur langsung jalan tanpa akun.
///  - **Opsional: hubungkan akun Google** dari halaman Profil. Setelah
///    terhubung, data bareng ikut akun itu dan langsung disinkronkan.
///  - Tanpa server (`SyncConfig` kosong) semua fungsi ini jadi no-op dan
///    fiturnya dimatikan.
class SharedSync {
  SharedSync._();

  /// Harus sama dengan intent-filter di AndroidManifest.xml.
  static const String redirectUrl = 'myduit://login-callback';

  static bool _ready = false;
  static bool _listening = false;
  static Future<void>? _initFuture;
  static bool _pendingLink = false;

  /// Ada sesi aktif (anonim atau Google).
  static final ValueNotifier<bool> signedIn = ValueNotifier<bool>(false);

  /// Akun Google sudah terhubung (bukan lagi akun anonim).
  static final ValueNotifier<bool> linkedGoogle = ValueNotifier<bool>(false);

  static bool get isConfigured => SyncConfig.isConfigured;
  static bool get isReady => _ready;
  static bool get isGoogleLinked => linkedGoogle.value;
  static String get accountEmail => SharedLedger.myEmail();
  static String get accountName => SharedLedger.myLabel();

  // -------------------------------------------------------------- init

  static Future<void> _ensureInit() {
    return _initFuture ??= () async {
      try {
        await Supabase.initialize(
          url: SyncConfig.supabaseUrl,
          publishableKey: SyncConfig.supabaseAnonKey,
          debug: false,
        );
      } catch (_) {
        // Sudah pernah diinisialisasi di proses ini.
      }

      try {
        final c = Supabase.instance.client;
        if (!_listening) {
          _listening = true;
          c.auth.onAuthStateChange.listen(
            (data) {
              final u = data.session?.user;
              if (u != null) unawaited(_remember(u));
            },
            onError: (Object err) => _onAuthError(err),
          );
        }
        final u = c.auth.currentUser;
        if (u != null) await _remember(u);
      } catch (_) {
        // Biarkan — akan dicoba lagi di pemanggilan berikutnya.
      }
    }();
  }

  /// Ingat identitas di HP. Kalau uid berubah (pindah akun), data lokal akun
  /// lama dibuang dulu, lalu tarik data akun yang baru.
  static Future<void> _remember(User u) async {
    final prev = SharedLedger.myUserId();
    final changed = prev.isNotEmpty && prev != u.id;
    if (changed) await SharedLedger.resetLocal();

    final meta = u.userMetadata ?? const <String, dynamic>{};
    final email = u.email ?? '';
    final fallback = email.isEmpty ? 'Aku' : email.split('@').first;
    final raw = (meta['full_name'] ?? meta['name'] ?? '').toString().trim();
    final label = raw.isEmpty ? fallback : raw;

    await SharedLedger.setIdentity(userId: u.id, label: label, email: email);
    _ready = true;
    signedIn.value = true;
    linkedGoogle.value = !u.isAnonymous;

    if (changed || (linkedGoogle.value && prev.isEmpty)) {
      unawaited(_pullQuietly());
    }
  }

  static Future<void> _pullQuietly() async {
    try {
      await syncNow();
    } catch (_) {}
  }

  /// Tukar error hasil-deep-link: kalau tautan Google gagal karena akun itu
  /// sudah dipakai user lain, langsung alihkan ke "masuk ke akun itu".
  static void _onAuthError(Object err) {
    final msg = err.toString().toLowerCase();
    final alreadyLinked = msg.contains('already') ||
        msg.contains('identity_already_exists') ||
        msg.contains('conflict');

    if (_pendingLink && alreadyLinked) {
      _pendingLink = false;
      unawaited(_signInToExistingGoogleAccount());
      return;
    }
    _pendingLink = false;
  }

  /// Siapkan Supabase + identitas. Default-nya login anonim kalau belum ada
  /// sesi; kalau user sudah menghubungkan Google, sesi itu yang dipakai.
  static Future<bool> ensureReady() async {
    if (!SyncConfig.isConfigured) return false;
    await _ensureInit();

    try {
      final c = Supabase.instance.client;
      if (c.auth.currentSession == null) {
        await c.auth.signInAnonymously();
      }
      final u = c.auth.currentUser;
      if (u != null) {
        await _remember(u);
        return true;
      }
    } catch (_) {
      // Offline atau server mati — coba lagi lain kali.
    }
    return false;
  }

  // ---------------------------------------------------------- akun Google

  /// "Hubungkan dengan Google".
  ///
  /// Kalau HP ini sudah punya data bareng di akun anonim, identitas Google
  /// **ditautkan** ke akun yang sama (uid tidak berubah → data tidak hilang).
  /// Kalau belum punya data, langsung masuk ke akun Google yang sudah ada
  /// (akun yang sama dengan HP pasangan) dan tarik datanya.
  static Future<void> connectGoogle() async {
    if (!SyncConfig.isConfigured) {
      throw SharedSyncException('Server belum diatur.');
    }
    await ensureReady();
    final c = Supabase.instance.client;
    final u = c.auth.currentUser;

    if (u != null && !u.isAnonymous) {
      await syncNow();
      return;
    }

    final hasLocalData = SharedLedger.goals().isNotEmpty;
    if (hasLocalData && u != null) {
      _pendingLink = true;
      await c.auth.linkIdentity(
        OAuthProvider.google,
        redirectTo: redirectUrl,
      );
      return;
    }
    await _signInToExistingGoogleAccount();
  }

  static Future<void> _signInToExistingGoogleAccount() async {
    try {
      await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: redirectUrl,
      );
    } catch (_) {
      throw SharedSyncException('Gagal membuka login Google. Periksa koneksi.');
    }
  }

  /// Putuskan akun Google: sesi dihapus lalu kembali jadi identitas anonim.
  static Future<void> disconnectGoogle() async {
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {}
    await SharedLedger.clearIdentity();
    await SharedLedger.resetLocal();
    _ready = false;
    linkedGoogle.value = false;
    signedIn.value = false;
    await ensureReady();
  }

  static SupabaseClient get _c => Supabase.instance.client;

  // ----------------------------------------------------------- tulis

  /// Buat target bareng + kode undangan. Server yang menentukan id target.
  static Future<SharedGoal> createGoal({
    required String name,
    required double target,
    required String label,
  }) async {
    if (!await ensureReady()) {
      throw SharedSyncException('Belum tersambung ke server.');
    }
    await SharedLedger.setMyLabel(label);

    Map<String, dynamic>? row;
    var code = SharedLedger.newInviteCode();
    for (var attempt = 0; attempt < 4; attempt++) {
      try {
        final res = await _c.rpc('shared_create_goal', params: {
          'p_code': code,
          'p_name': name,
          'p_target': target.round(),
          'p_label': label,
        });
        row = Map<String, dynamic>.from(res as Map);
        break;
      } catch (e) {
        // Bentrok kode undangan (sangat jarang) — coba kode lain.
        if (attempt == 3) rethrow;
        code = SharedLedger.newInviteCode();
      }
    }

    final remote = SharedGoal.fromServer(row!);
    final goal = SharedGoal(
      id: remote.id,
      name: remote.name,
      target: remote.target,
      inviteCode: remote.inviteCode,
      createdAt: remote.createdAt,
      updatedAt: remote.updatedAt,
      isOwner: true,
    );
    await SharedLedger.saveGoal(goal);
    await SharedLedger.saveMember(SharedMember(
      goalId: goal.id,
      userId: SharedLedger.myUserId(),
      label: label,
      joinedAt: DateTime.now(),
    ));
    return goal;
  }

  /// Gabung ke target bareng pakai kode undangan.
  static Future<SharedGoal> joinGoal({
    required String code,
    required String label,
  }) async {
    if (!await ensureReady()) {
      throw SharedSyncException('Belum tersambung ke server.');
    }
    await SharedLedger.setMyLabel(label);

    final normalized = code.trim().toUpperCase();
    if (normalized.length < 6) {
      throw SharedSyncException(AppStrings.sharedCodeEmpty);
    }
    // Kode milik sendiri (atau target yang sudah diikuti) ditolak lokal,
    // jadi tidak perlu nunggu jawaban server.
    final _localGoals = SharedLedger.goals();
    debugPrint('[join] code=$normalized local=${_localGoals.map((g) => g.inviteCode).toList()}');
    for (final g in _localGoals) {
      if (g.inviteCode.trim().toUpperCase() == normalized) {
        throw SharedSyncException(AppStrings.sharedJoinSelf);
      }
    }

    Map<String, dynamic> row;
    try {
      final res = await _c.rpc('shared_join_goal', params: {
        'p_code': normalized,
        'p_label': label,
      });
      row = Map<String, dynamic>.from(res as Map);
    } catch (e) {
      final msg = e.toString().toUpperCase();
      if (msg.contains('SUDAH_JADI_ANGGOTA')) {
        throw SharedSyncException(AppStrings.sharedJoinSelf);
      }
      if (msg.contains('KODE_TIDAK_DITEMUKAN') || msg.contains('PGRST')) {
        throw SharedSyncException('Kode tidak ditemukan. Cek lagi kodenya.');
      }
      throw SharedSyncException('Gagal gabung: periksa koneksi.');
    }

    final remote = SharedGoal.fromServer(row);
    final goal = SharedGoal(
      id: remote.id,
      name: remote.name,
      target: remote.target,
      inviteCode: remote.inviteCode,
      createdAt: remote.createdAt,
      updatedAt: remote.updatedAt,
      isOwner: false,
    );
    await SharedLedger.saveGoal(goal);
    await SharedLedger.saveMember(SharedMember(
      goalId: goal.id,
      userId: SharedLedger.myUserId(),
      label: label,
      joinedAt: DateTime.now(),
    ));
    return goal;
  }

  // ----------------------------------------------------------- sinkron

  /// Kirim entri lokal yang belum terkirim. Mengembalikan jumlah terkirim.
  /// Balapan antar-proses aman: kirim ulang baris yang sama = no-op.
  static Future<int> pushDirty() async {
    if (!_ready) return 0;
    final dirty = SharedLedger.pendingEntries();
    if (dirty.isEmpty) return 0;

    final rows = dirty
        .map((e) => {
              'id': e.id,
              'goal_id': e.goalId,
              'user_id': e.userId,
              'label': e.label,
              'kind': e.kind,
              'amount': e.amount.round(),
              'at': e.at.toUtc().toIso8601String(),
            })
        .toList();

    await _c.from('shared_entries').upsert(rows);
    await SharedLedger.markSynced(dirty.map((e) => e.id));
    return dirty.length;
  }

  /// Tarik semua data yang boleh saya lihat (RLS yang menyaring).
  static Future<void> pullAll() async {
    if (!_ready) return;

    final goals = List<Map<String, dynamic>>.from(
      await _c.from('shared_goals').select(),
    );
    final members = List<Map<String, dynamic>>.from(
      await _c.from('shared_members').select(),
    );
    final entries = List<Map<String, dynamic>>.from(
      await _c.from('shared_entries')
          .select()
          .order('at', ascending: false)
          .limit(5000),
    );

    await SharedLedger.mergeFromServer(
      goalRows: goals,
      memberRows: members,
      entryRows: entries,
    );
  }

  /// Sinkron penuh: kirim antrean dulu, baru tarik. Mengembalikan true kalau
  /// server sempat dihubungi.
  static Future<bool> syncNow() async {
    if (!await ensureReady()) return false;
    try {
      await pushDirty();
      await pullAll();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Untuk tombol "Sinkronkan": melempar pesan kalau gagal, supaya UI bisa
  /// menampilkan alasannya.
  static Future<void> syncOrThrow() async {
    if (!await ensureReady()) {
      throw SharedSyncException('Belum tersambung ke server.');
    }
    try {
      await pushDirty();
      await pullAll();
    } catch (e) {
      throw SharedSyncException('Gagal sinkron. Coba lagi.');
    }
  }
}
