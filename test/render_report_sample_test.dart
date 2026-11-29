import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_duit/services/excel_export.dart';

/// Renders the workbook from a fixed ledger so the output can be opened by a
/// real spreadsheet reader instead of being taken on trust.
void main() {
  test('render sample workbook', () async {
  const wallets = [
    {'id': 'wallet_1', 'name': 'Bank Account'},
    {'id': 'wallet_2', 'name': 'E-Wallet'},
    {'id': 'wallet_4', 'name': 'Cash'},
  ];
  const categories = [
    {'id': 'cat_1', 'name': 'Makanan'},
    {'id': 'cat_6', 'name': 'Gaji'},
    {'id': 'cat_auto_id_dana_income', 'name': 'Masuk DANA'},
    {'id': 'cat_auto_id_dana_expense', 'name': 'Keluar DANA'},
  ];

  final rows = <Map<String, dynamic>>[
    {
      'id': 'tx_1',
      'type': 'expense',
      'amount': 15000.0,
      'walletId': 'wallet_2',
      'categoryId': 'cat_auto_id_dana_expense',
      'description': 'TOKO SUMBER REJEKI',
      'dateTime': '2026-09-27T14:50',
      'sourceApp': 'id.dana',
    },
    {
      'id': 'tx_2',
      'type': 'income',
      'amount': 250000.0,
      'walletId': 'wallet_2',
      'categoryId': 'cat_auto_id_dana_income',
      'description': 'BUDI',
      'dateTime': '2026-09-27T09:12',
      'sourceApp': 'id.dana',
    },
    {
      'id': 'tx_3',
      'type': 'transfer',
      'amount': 100000.0,
      'walletId': 'wallet_1',
      'destinationWalletId': 'wallet_2',
      'categoryId': 'cat_1',
      'description': 'Top up e-wallet',
      'dateTime': '2026-09-26T20:00',
    },
    {
      'id': 'tx_4',
      'type': 'expense',
      'amount': 4500000.0,
      'walletId': 'wallet_1',
      'categoryId': 'cat_1',
      'description': 'Sewa apartemen September',
      'dateTime': '2026-09-01T08:30',
    },
    {
      'id': 'tx_5',
      'type': 'income',
      'amount': 8500000.0,
      'walletId': 'wallet_1',
      'categoryId': 'cat_6',
      'description': 'Gaji September',
      'dateTime': '2026-09-01T07:00',
    },
    {
      'id': 'tx_6',
      'type': 'expense',
      'amount': 22000.0,
      'walletId': 'wallet_4',
      'categoryId': 'cat_1',
      'description': null,
      'dateTime': '2026-08-31T12:00',
    },
  ];

  final period = ExportPeriod(
    label: 'September 2026',
    from: DateTime(2026, 9, 1),
    to: DateTime(2026, 9, 30, 23, 59, 59),
  );

  final inPeriod = rows
      .where((tx) => period.contains(DateTime.parse(tx['dateTime'] as String)))
      .toList();

  final bytes = ExcelExporter.buildBytes(
    inPeriod,
    period,
    wallets: wallets,
    categories: categories,
    totalBalance: 1234567.0,
  );

  final out = File('/tmp/sample_report.xlsx');
  await out.writeAsBytes(bytes);
  stdout.writeln('wrote ${out.path} (${bytes.length} bytes, ${inPeriod.length} rows)');

  // The empty-period path is the one most likely to produce a corrupt file.
  final emptyBytes = ExcelExporter.buildBytes(
    const [],
    const ExportPeriod(label: 'Oktober 2026'),
    wallets: wallets,
    categories: categories,
    totalBalance: 0,
  );
  await File('/tmp/sample_empty.xlsx').writeAsBytes(emptyBytes);
  stdout.writeln('wrote /tmp/sample_empty.xlsx (${emptyBytes.length} bytes)');
  });
}
