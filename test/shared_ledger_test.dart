import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:my_duit/services/database_service.dart';
import 'package:my_duit/services/shared_ledger.dart';

void main() {
  late Directory tmp;

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('myduit_test');
    Hive.init(tmp.path);
  });

  setUp(() async {
    for (final name in [
      DatabaseService.sharedGoalsBox,
      DatabaseService.sharedMembersBox,
      DatabaseService.sharedEntriesBox,
      DatabaseService.profileBox,
    ]) {
      await Hive.openBox(name);
      await Hive.box(name).clear();
    }
  });

  test('newId menghasilkan UUID v4 yang unik', () {
    final ids = List.generate(200, (_) => SharedLedger.newId()).toSet();
    expect(ids.length, 200);
    for (final id in ids) {
      expect(
        id,
        matches(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$'),
      );
    }
  });

  test('kode undangan 8 karakter dari alfabet aman', () {
    for (var i = 0; i < 50; i++) {
      final c = SharedLedger.newInviteCode();
      expect(c.length, 8);
      expect(c, matches(r'^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}$'));
    }
  });

  test('stat: total, setor, tarik, dan pembagian per orang', () async {
    await SharedLedger.setIdentity(userId: 'me-uuid', label: 'Fiqih');
    await SharedLedger.saveGoal(SharedGoal(
      id: 'g1',
      name: 'Dana Nikah',
      target: 1000,
      inviteCode: 'KODE1234',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ));
    await SharedLedger.saveMember(SharedMember(
      goalId: 'g1',
      userId: 'me-uuid',
      label: 'Fiqih',
      joinedAt: DateTime.now(),
    ));
    await SharedLedger.saveMember(SharedMember(
      goalId: 'g1',
      userId: 'dia-uuid',
      label: 'Dia',
      joinedAt: DateTime.now(),
    ));

    await SharedLedger.addEntry(
        goalId: 'g1', kind: 'deposit', amount: 100, label: 'Fiqih');
    await SharedLedger.addEntry(
        goalId: 'g1', kind: 'withdraw', amount: 30, label: 'Fiqih');

    final raw = SharedEntry(
      id: SharedLedger.newId(),
      goalId: 'g1',
      userId: 'dia-uuid',
      label: 'Dia',
      kind: 'deposit',
      amount: 50,
      at: DateTime.now(),
    );
    await SharedLedger.saveMember(SharedMember(
        goalId: 'g1',
        userId: 'dia-uuid',
        label: 'Dia',
        joinedAt: DateTime.now()));
    await SharedLedger.stat('g1'); // pastikan tidak crash sebelum dijurnal

    // Suntik entri partner lewat merge supaya lewat jalur yang sama dengan server.
    await SharedLedger.mergeFromServer(
      goalRows: [
        {
          'id': 'g1',
          'name': 'Dana Nikah',
          'target': 1000,
          'invite_code': 'KODE1234',
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        }
      ],
      memberRows: [
        {'goal_id': 'g1', 'user_id': 'me-uuid', 'label': 'Fiqih', 'joined_at': DateTime.now().toIso8601String()},
        {'goal_id': 'g1', 'user_id': 'dia-uuid', 'label': 'Dia', 'joined_at': DateTime.now().toIso8601String()},
      ],
      entryRows: [
        {
          'id': raw.id,
          'goal_id': 'g1',
          'user_id': 'dia-uuid',
          'label': 'Dia',
          'kind': 'deposit',
          'amount': 50,
          'at': DateTime.now().toIso8601String(),
        },
      ],
    );

    final s = SharedLedger.stat('g1');
    expect(s.deposited, 150);
    expect(s.withdrawn, 30);
    expect(s.total, 120);
    expect(s.progress, closeTo(0.12, 0.0001));
    expect(s.memberCount, 2);
    expect(s.shareOf('me-uuid'), closeTo(100 / 150, 0.0001));
    expect(s.shareOf('dia-uuid'), closeTo(50 / 150, 0.0001));
    expect(s.shares['me-uuid']!.net, 70);
    expect(s.shares['dia-uuid']!.net, 50);

    // 2 entri lokal masih antre, 1 entri dari server sudah bersih
    expect(SharedLedger.pendingEntries().length, 2);
  });

  test('mergeFromServer idempoten dan tidak menimpa entri lokal', () async {
    await SharedLedger.setIdentity(userId: 'me-uuid', label: 'Fiqih');
    final local = await SharedLedger.addEntry(
        goalId: 'g1', kind: 'deposit', amount: 25, label: 'Fiqih');

    final remoteRows = [
      {
        'id': local.id,
        'goal_id': 'g1',
        'user_id': 'me-uuid',
        'label': 'Fiqih',
        'kind': 'deposit',
        'amount': 25,
        'at': local.at.toIso8601String(),
      }
    ];
    final goalRows = [
      {
        'id': 'g1',
        'name': 'Dana Nikah',
        'target': 500,
        'invite_code': 'KODE1234',
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      }
    ];
    final memberRows = [
      {'goal_id': 'g1', 'user_id': 'me-uuid', 'label': 'Fiqih', 'joined_at': DateTime.now().toIso8601String()},
    ];

    await SharedLedger.mergeFromServer(
        goalRows: goalRows, memberRows: memberRows, entryRows: remoteRows);
    await SharedLedger.mergeFromServer(
        goalRows: goalRows, memberRows: memberRows, entryRows: remoteRows);

    // Tidak duplikat, dan entri yang sudah ada di server ditandai bersih.
    expect(SharedLedger.entries('g1').length, 1);
    expect(SharedLedger.pendingEntries(), isEmpty);
    expect(SharedLedger.stat('g1').total, 25);
  });
}
