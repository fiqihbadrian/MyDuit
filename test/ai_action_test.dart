import 'package:flutter_test/flutter_test.dart';
import 'package:my_duit/services/ai_actions.dart';

void main() {
  test('parse bentuk standar {tool, args}', () {
    final a = AiAction.fromMap({
      'tool': 'add_transaction',
      'args': {'type': 'expense', 'amount': 15000, 'walletId': 'w1'},
    });
    expect(a.tool, 'add_transaction');
    expect(a.args['amount'], 15000);
    expect(a.args['type'], 'expense');
  });

  test('parse bentuk datar {type: nama_tool, ...}', () {
    final a = AiAction.fromMap({
      'type': 'add_wallet',
      'name': 'Gopay',
      'balance': 50000,
    });
    expect(a.tool, 'add_wallet');
    expect(a.args['name'], 'Gopay');
    expect(a.args['balance'], 50000);
    expect(a.args.containsKey('type'), isFalse);
  });

  test('parse bentuk {tool, args} dengan sisa key datar', () {
    final a = AiAction.fromMap({
      'tool': 'add_category',
      'args': {'name': 'Kopi'},
      'type': 'expense',
    });
    expect(a.tool, 'add_category');
    expect(a.args['name'], 'Kopi');
    expect(a.args['type'], 'expense');
  });

  test('rupiah', () {
    expect(AiActions.rupiah(15000), 'Rp 15.000');
    expect(AiActions.rupiah(0), 'Rp 0');
    expect(AiActions.rupiah(1234567), 'Rp 1.234.567');
  });

  test('parse args berupa string JSON', () {
    final a = AiAction.tryParse({
      'tool': 'add_wallet',
      'arguments': '{"name":"Gopay","balance":50000}',
    });
    expect(a, isNotNull);
    expect(a!.tool, 'add_wallet');
    expect(a.args['name'], 'Gopay');
    expect(a.args['balance'], 50000);
  });

  test('parse bentuk objek fungsi OpenAI', () {
    final a = AiAction.tryParse({
      'function': {
        'name': 'add_goal',
        'arguments': {'name': 'Laptop', 'targetAmount': 5000000},
      },
    });
    expect(a!.tool, 'add_goal');
    expect(a.args['name'], 'Laptop');
    expect(a.args['targetAmount'], 5000000);
  });

  test('parse bentuk map berkunci nama tool', () {
    final a = AiAction.tryParse({
      'delete_transaction': {'id': 'trx_1'},
    });
    expect(a!.tool, 'delete_transaction');
    expect(a.args['id'], 'trx_1');
  });

  test('args mengandung String tidak membuat apply crash karena tipe salah', () {
    final a = AiAction.fromMap({
      'tool': 'set_weekly_plan',
      'args': {'weekStartsOn': '3', 'autoSavePercent': '10'},
    });
    expect(a.args['weekStartsOn'], '3');
  });
}
