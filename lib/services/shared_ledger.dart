import 'dart:math';

import 'package:hive_flutter/hive_flutter.dart';

import 'database_service.dart';
import 'cloud_sync_hook.dart';

/// Satu target tabungan yang dipakai bareng dua orang.
class SharedGoal {
  final String id;
  final String name;
  final double target;
  final String inviteCode;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isOwner;

  SharedGoal({
    required this.id,
    required this.name,
    required this.target,
    required this.inviteCode,
    required this.createdAt,
    required this.updatedAt,
    this.isOwner = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'target': target,
        'inviteCode': inviteCode,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'isOwner': isOwner,
      };

  factory SharedGoal.fromMap(Map<String, dynamic> m) => SharedGoal(
        id: m['id'] as String,
        name: (m['name'] ?? '').toString(),
        target: (m['target'] as num?)?.toDouble() ?? 0,
        inviteCode: (m['inviteCode'] ?? '').toString(),
        createdAt: DateTime.tryParse((m['createdAt'] ?? '').toString()) ??
            DateTime.now(),
        updatedAt: DateTime.tryParse((m['updatedAt'] ?? '').toString()) ??
            DateTime.now(),
        isOwner: m['isOwner'] == true,
      );

  /// Baris dari tabel `shared_goals` (snake_case).
  factory SharedGoal.fromServer(Map<String, dynamic> r) => SharedGoal(
        id: r['id'] as String,
        name: (r['name'] ?? '').toString(),
        target: (r['target'] as num?)?.toDouble() ?? 0,
        inviteCode: (r['invite_code'] ?? '').toString(),
        createdAt:
            DateTime.tryParse((r['created_at'] ?? '').toString()) ?? DateTime.now(),
        updatedAt:
            DateTime.tryParse((r['updated_at'] ?? '').toString()) ?? DateTime.now(),
      );
}

/// Satu orang yang ikut di sebuah target bareng.
class SharedMember {
  final String goalId;
  final String userId;
  final String label;
  final DateTime joinedAt;

  SharedMember({
    required this.goalId,
    required this.userId,
    required this.label,
    required this.joinedAt,
  });

  Map<String, dynamic> toMap() => {
        'goalId': goalId,
        'userId': userId,
        'label': label,
        'joinedAt': joinedAt.toIso8601String(),
      };

  factory SharedMember.fromMap(Map<String, dynamic> m) => SharedMember(
        goalId: m['goalId'] as String,
        userId: m['userId'] as String,
        label: (m['label'] ?? 'Anggota').toString(),
        joinedAt: DateTime.tryParse((m['joinedAt'] ?? '').toString()) ??
            DateTime.now(),
      );

  factory SharedMember.fromServer(Map<String, dynamic> r) => SharedMember(
        goalId: r['goal_id'] as String,
        userId: r['user_id'] as String,
        label: (r['label'] ?? 'Anggota').toString(),
        joinedAt:
            DateTime.tryParse((r['joined_at'] ?? '').toString()) ?? DateTime.now(),
      );
}

/// Satu baris kejadian: setoran ('deposit') atau penarikan ('withdraw').
///
/// Baris ini **abadi** — tidak pernah diedit atau dihapus. Koreksi dilakukan
/// dengan menambah baris baru. Karena itu dua HP bisa offline lalu digabung
/// cukup dengan "gabung by id" tanpa konflik.
class SharedEntry {
  final String id;
  final String goalId;
  final String userId;
  final String label;
  final String kind; // 'deposit' | 'withdraw'
  final double amount;
  final DateTime at;
  final bool dirty; // belum terkirim ke server

  SharedEntry({
    required this.id,
    required this.goalId,
    required this.userId,
    required this.label,
    required this.kind,
    required this.amount,
    required this.at,
    this.dirty = true,
  });

  bool get isDeposit => kind == 'deposit';

  double get signedAmount => isDeposit ? amount : -amount;

  Map<String, dynamic> toMap() => {
        'id': id,
        'goalId': goalId,
        'userId': userId,
        'label': label,
        'kind': kind,
        'amount': amount,
        'at': at.toIso8601String(),
        'dirty': dirty,
      };

  factory SharedEntry.fromMap(Map<String, dynamic> m) => SharedEntry(
        id: m['id'] as String,
        goalId: m['goalId'] as String,
        userId: (m['userId'] ?? '').toString(),
        label: (m['label'] ?? 'Anggota').toString(),
        kind: (m['kind'] ?? 'deposit').toString(),
        amount: (m['amount'] as num?)?.toDouble() ?? 0,
        at: DateTime.tryParse((m['at'] ?? '').toString()) ?? DateTime.now(),
        dirty: m['dirty'] == true,
      );

  factory SharedEntry.fromServer(Map<String, dynamic> r) => SharedEntry(
        id: r['id'] as String,
        goalId: r['goal_id'] as String,
        userId: (r['user_id'] ?? '').toString(),
        label: (r['label'] ?? 'Anggota').toString(),
        kind: (r['kind'] ?? 'deposit').toString(),
        amount: (r['amount'] as num?)?.toDouble() ?? 0,
        at: DateTime.tryParse((r['at'] ?? '').toString()) ?? DateTime.now(),
        dirty: false,
      );

  SharedEntry copyWith({bool? dirty}) => SharedEntry(
        id: id,
        goalId: goalId,
        userId: userId,
        label: label,
        kind: kind,
        amount: amount,
        at: at,
        dirty: dirty ?? this.dirty,
      );
}

/// Kontribusi satu orang di sebuah target bareng.
class MemberShare {
  final String userId;
  final String label;
  final double deposited;
  final double withdrawn;

  MemberShare({
    required this.userId,
    required this.label,
    required this.deposited,
    required this.withdrawn,
  });

  double get net => deposited - withdrawn;
}

/// Angka siap-tampil untuk satu target bareng.
class SharedGoalStat {
  final SharedGoal goal;
  final List<SharedEntry> entries;
  final Map<String, MemberShare> shares;

  SharedGoalStat({required this.goal, required this.entries, required this.shares});

  double get deposited =>
      entries.where((e) => e.isDeposit).fold(0.0, (a, e) => a + e.amount);

  double get withdrawn =>
      entries.where((e) => !e.isDeposit).fold(0.0, (a, e) => a + e.amount);

  /// Saldo terkumpul = semua setoran dikurangi semua penarikan.
  double get total => deposited - withdrawn;

  double get progress =>
      goal.target > 0 ? (total / goal.target).clamp(0.0, 1.0) : 0.0;

  double get remaining => (goal.target - total).clamp(0.0, double.infinity);

  List<MemberShare> get sortedShares {
    final list = shares.values.toList();
    list.sort((a, b) => b.net.compareTo(a.net));
    return list;
  }

  int get memberCount => shares.length;

  bool get isCompleted => goal.target > 0 && total >= goal.target;

  /// Bagian kontribusi satu orang (0..1) dari total setoran semua orang.
  double shareOf(String userId) {
    if (deposited <= 0) return 0;
    final s = shares[userId];
    if (s == null) return 0;
    return (s.deposited / deposited).clamp(0.0, 1.0);
  }
}

/// Penyimpanan lokal ledger bareng (Hive) + logika gabung.
///
/// Sengaja tanpa akses jaringan: semua yang bisa dikerjakan offline dikerjakan
/// di sini, sisanya urusan SharedSyncService.
class SharedLedger {
  SharedLedger._();

  static Box get _goals => Hive.box(DatabaseService.sharedGoalsBox);
  static Box get _members => Hive.box(DatabaseService.sharedMembersBox);
  static Box get _entries => Hive.box(DatabaseService.sharedEntriesBox);

  static const String profileUserIdKey = 'sharedUserId';
  static const String profileLabelKey = 'sharedLabel';
  static const String profileEmailKey = 'sharedEmail';

  // ------------------------------------------------------------------ id

  static final Random _rng = Random.secure();

  /// UUID v4 — dibuat di HP supaya baris bisa dikirim ulang tanpa duplikat.
  static String newId() {
    final b = List<int>.generate(16, (_) => _rng.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    String hex(int v) => v.toRadixString(16).padLeft(2, '0');
    final h = b.map(hex).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-'
        '${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  static const String _codeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  /// Kode undangan 8 karakter tanpa huruf/angka yang mirip (0/O, 1/I/L).
  static String newInviteCode() {
    return List.generate(8, (_) => _codeAlphabet[_rng.nextInt(_codeAlphabet.length)])
        .join();
  }

  // ------------------------------------------------------------- identity

  static String myUserId() {
    final v = Hive.box(DatabaseService.profileBox).get(profileUserIdKey);
    return (v ?? '').toString();
  }

  static String myLabel() {
    final v = Hive.box(DatabaseService.profileBox).get(profileLabelKey);
    final s = (v ?? '').toString().trim();
    return s.isEmpty ? 'Aku' : s;
  }

  static String myEmail() {
    final v = Hive.box(DatabaseService.profileBox).get(profileEmailKey);
    return (v ?? '').toString();
  }

  static Future<void> setIdentity({
    required String userId,
    required String label,
    String email = '',
  }) async {
    final box = Hive.box(DatabaseService.profileBox);
    await box.put(profileUserIdKey, userId);
    await box.put(profileLabelKey, label);
    await box.put(profileEmailKey, email);
  }

  static Future<void> clearIdentity() async {
    final box = Hive.box(DatabaseService.profileBox);
    await box.delete(profileUserIdKey);
    await box.delete(profileLabelKey);
    await box.delete(profileEmailKey);
  }

  static Future<void> setMyLabel(String label) async {
    await Hive.box(DatabaseService.profileBox).put(profileLabelKey, label.trim());
  }

  /// Buang semua data bareng di HP ini (dipakai saat pindah akun Google).
  static Future<void> resetLocal() async {
    await _goals.clear();
    await _members.clear();
    await _entries.clear();
  }

  // ------------------------------------------------------------- reads

  static List<SharedGoal> goals() {
    final list = _goals.values
        .map((v) => SharedGoal.fromMap(Map<String, dynamic>.from(v as Map)))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  static SharedGoal? goal(String id) {
    final raw = _goals.get(id);
    if (raw == null) return null;
    return SharedGoal.fromMap(Map<String, dynamic>.from(raw as Map));
  }

  static List<SharedMember> members(String goalId) {
    final list = _members.values
        .map((v) => SharedMember.fromMap(Map<String, dynamic>.from(v as Map)))
        .where((m) => m.goalId == goalId)
        .toList();
    list.sort((a, b) => a.joinedAt.compareTo(b.joinedAt));
    return list;
  }

  static List<SharedEntry> entries(String goalId) {
    final list = _entries.values
        .map((v) => SharedEntry.fromMap(Map<String, dynamic>.from(v as Map)))
        .where((e) => e.goalId == goalId)
        .toList();
    list.sort((a, b) => b.at.compareTo(a.at));
    return list;
  }

  static SharedGoalStat stat(String goalId) {
    final g = goal(goalId) ??
        SharedGoal(
          id: goalId,
          name: '',
          target: 0,
          inviteCode: '',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
    final list = entries(goalId);
    final shares = <String, MemberShare>{};

    // Daftarkan semua anggota dulu supaya yang belum pernah setor tetap tampil.
    for (final m in members(goalId)) {
      shares[m.userId] =
          MemberShare(userId: m.userId, label: m.label, deposited: 0, withdrawn: 0);
    }

    for (final e in list) {
      var label = e.label;
      if (label.isEmpty) {
        label = 'Anggota';
        for (final m in members(goalId)) {
          if (m.userId == e.userId) {
            label = m.label;
            break;
          }
        }
      }
      final cur = shares[e.userId];
      if (cur == null) {
        shares[e.userId] = MemberShare(
          userId: e.userId,
          label: label,
          deposited: e.isDeposit ? e.amount : 0,
          withdrawn: e.isDeposit ? 0 : e.amount,
        );
      } else {
        shares[e.userId] = MemberShare(
          userId: cur.userId,
          label: cur.label,
          deposited: cur.deposited + (e.isDeposit ? e.amount : 0),
          withdrawn: cur.withdrawn + (e.isDeposit ? 0 : e.amount),
        );
      }
    }

    return SharedGoalStat(goal: g, entries: list, shares: shares);
  }

  static List<SharedEntry> pendingEntries() {
    return _entries.values
        .map((v) => SharedEntry.fromMap(Map<String, dynamic>.from(v as Map)))
        .where((e) => e.dirty)
        .toList();
  }

  static bool hasDirty() => pendingEntries().isNotEmpty;

  // ------------------------------------------------------------- writes

  static Future<void> saveGoal(SharedGoal g) async {
    await _goals.put(g.id, g.toMap());
    CloudSyncHook.markDirty();
  }

  static Future<void> saveMember(SharedMember m) async {
    await _members.put('${m.goalId}::${m.userId}', m.toMap());
    CloudSyncHook.markDirty();
  }

  /// Catat setoran/penarikan lokal. Langsung `dirty` supaya ikut terkirim
  /// saat ada koneksi.
  static Future<SharedEntry> addEntry({
    required String goalId,
    required String kind,
    required double amount,
    DateTime? at,
    String? label,
  }) async {
    final entry = SharedEntry(
      id: newId(),
      goalId: goalId,
      userId: myUserId(),
      label: label ?? myLabel(),
      kind: kind,
      amount: amount,
      at: at ?? DateTime.now(),
      dirty: true,
    );
    await _entries.put(entry.id, entry.toMap());
    CloudSyncHook.markDirty();
    return entry;
  }

  static Future<void> markSynced(Iterable<String> ids) async {
    for (final id in ids) {
      final raw = _entries.get(id);
      if (raw == null) continue;
      final e = SharedEntry.fromMap(Map<String, dynamic>.from(raw as Map));
      await _entries.put(id, e.copyWith(dirty: false).toMap());
    }
    CloudSyncHook.markDirty();
  }

  static Future<void> deleteGoal(String goalId) async {
    await _goals.delete(goalId);
    for (final m in members(goalId)) {
      await _members.delete('${m.goalId}::${m.userId}');
    }
    for (final e in entries(goalId)) {
      await _entries.delete(e.id);
    }
    CloudSyncHook.markDirty();
  }

  // ------------------------------------------------------------- merge

  /// Gabungkan data dari server ke lokal.
  ///
  /// Aturannya:
  ///  - target: server menang (kolom yang bisa berubah, last-write-wins)
  ///  - anggota: diganti utuh per target (server = sumber kebenaran)
  ///  - entri: **tidak pernah menimpa**; yang belum ada ditambahkan, yang
  ///    sudah ada tapi masih `dirty` ditandai terkirim.
  static Future<void> mergeFromServer({
    required List<Map<String, dynamic>> goalRows,
    required List<Map<String, dynamic>> memberRows,
    required List<Map<String, dynamic>> entryRows,
  }) async {
    final serverGoalIds = <String>{};

    for (final row in goalRows) {
      final remote = SharedGoal.fromServer(row);
      serverGoalIds.add(remote.id);
      final local = goal(remote.id);
      final merged = SharedGoal(
        id: remote.id,
        name: remote.name.isNotEmpty ? remote.name : (local?.name ?? ''),
        target: remote.target,
        inviteCode: remote.inviteCode.isNotEmpty
            ? remote.inviteCode
            : (local?.inviteCode ?? ''),
        createdAt: local?.createdAt ?? remote.createdAt,
        updatedAt: remote.updatedAt,
        isOwner: local?.isOwner ?? false,
      );
      await saveGoal(merged);
    }

    // Anggota: ganti utuh per target yang ikut turun.
    final byGoal = <String, List<Map<String, dynamic>>>{};
    for (final row in memberRows) {
      final gid = (row['goal_id'] ?? '').toString();
      if (!serverGoalIds.contains(gid)) continue;
      byGoal.putIfAbsent(gid, () => []).add(row);
    }
    for (final gid in byGoal.keys) {
      for (final m in members(gid)) {
        await _members.delete('${m.goalId}::${m.userId}');
      }
      for (final row in byGoal[gid]!) {
        await saveMember(SharedMember.fromServer(row));
      }
    }

    // Entri: gabung by id, jangan pernah menimpa.
    final newlySynced = <String>[];
    for (final row in entryRows) {
      final remote = SharedEntry.fromServer(row);
      if (!serverGoalIds.contains(remote.goalId)) continue;
      final localRaw = _entries.get(remote.id);
      if (localRaw == null) {
        await _entries.put(remote.id, remote.toMap());
      } else {
        final local =
            SharedEntry.fromMap(Map<String, dynamic>.from(localRaw as Map));
        if (local.dirty) newlySynced.add(remote.id);
      }
    }
    if (newlySynced.isNotEmpty) await markSynced(newlySynced);

    // Target lokal yang sudah tidak ada di server (mis. dikeluarkan) — jangan
    // dihapus otomatis di v1; biarlah pengguna yang memutuskan.
  }
}
