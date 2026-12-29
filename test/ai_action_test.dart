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
}
