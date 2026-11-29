import 'dart:io';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import 'database_service.dart';
import 'ewallet_catalog.dart';

/// Which slice of the ledger an export covers.
///
/// Kept as a plain date window rather than an enum of presets so the preview
/// count, the file name and the header block all read from the same source —
/// a "September 2026" that disagrees with the rows underneath is the one bug
/// a report can never recover from.
class ExportPeriod {
  const ExportPeriod({required this.label, this.from, this.to});

  final String label;
  final DateTime? from;
  final DateTime? to;

  bool contains(DateTime moment) {
    if (from != null && moment.isBefore(from!)) return false;
    if (to != null && moment.isAfter(to!)) return false;
    return true;
  }

  /// Only the parts the user actually chose, so "Semua data" does not print a
  /// range that implies the first record was created in 1970.
  String get rangeLabel {
    if (from == null && to == null) return 'Semua data';
    final format = DateFormat('d MMM yyyy');
    if (from != null && to != null) {
      return '${format.format(from!)} - ${format.format(to!)}';
    }
    return format.format((from ?? to)!);
  }
}

class ExcelExportResult {
  const ExcelExportResult({required this.file, required this.count});

  final File file;
  final int count;
}

class ExcelExporter {
  const ExcelExporter._();

  static const String _moneyFormat = '#,##0';
  static const int _incomeColor = 0xFF0B6E2E;
  static const int _expenseColor = 0xFFB42318;

  /// Months and years are read off the data instead of generated, so the picker
  /// never offers a period that would export an empty file.
  static List<DateTime> monthsWithData() => _buckets((d) => DateTime(d.year, d.month));

  static List<DateTime> yearsWithData() => _buckets((d) => DateTime(d.year));

  static List<DateTime> _buckets(DateTime Function(DateTime) key) {
    final seen = <String, DateTime>{};
    for (final tx in DatabaseService.getTransactions()) {
      final at = _momentOf(tx);
      if (at == null) continue;
      final bucket = key(at);
      seen['${bucket.year}-${bucket.month}-${bucket.day}'] = bucket;
    }
    final list = seen.values.toList()..sort((a, b) => b.compareTo(a));
    return list;
  }

  static DateTime? _momentOf(Map<String, dynamic> tx) {
    final raw = tx['dateTime'] ?? tx['createdAt'];
    if (raw is! String) return null;
    return DateTime.tryParse(raw);
  }

  /// Sorted oldest-first: a ledger reads downwards, and the running totals in
  /// the summary only make sense in that order.
  static List<Map<String, dynamic>> transactionsIn(ExportPeriod period) {
    final rows = DatabaseService.getTransactions()
        .where((tx) => period.contains(_momentOf(tx) ?? DateTime(1970)))
        .toList();
    rows.sort((a, b) => (_momentOf(a) ?? DateTime(1970))
        .compareTo(_momentOf(b) ?? DateTime(1970)));
    return rows;
  }

  static String defaultFileName(ExportPeriod period) {
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    return 'MyUang_Transaksi_${_slug(period.label)}_$stamp.xlsx';
  }

  static String _slug(String value) =>
      value.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_').replaceAll(RegExp(r'^_|_$'), '');

  /// The workbook as bytes, with nothing written yet.
  ///
  /// Used when the user picks the destination themselves: writing to the
  /// private folder first and then asking where it should have gone leaves a
  /// second copy behind that nobody will ever find.
  static List<int> bytesFor(ExportPeriod period) =>
      buildBytes(transactionsIn(period), period);

  /// The always-writable copy. Android 10+ blocks a raw path write to
  /// /storage/emulated/0/Download and the app is not allowed to hold
  /// MANAGE_EXTERNAL_STORAGE, so this private copy is what the share sheet
  /// hands out — and the one that survives the user cancelling the save
  /// dialog.
  static Future<ExcelExportResult> exportToPrivateStorage(
    ExportPeriod period,
    List<int> bytes,
  ) async {
    final file = await _writeToDownloads(bytes, defaultFileName(period));
    return ExcelExportResult(file: file, count: transactionsIn(period).length);
  }

  static Future<File> _writeToDownloads(List<int> bytes, String fileName) async {
    Directory directory;
    if (Platform.isAndroid) {
      directory = await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();
    } else {
      directory = await getApplicationDocumentsDirectory();
    }

    final target = Directory('${directory.path}/exports');
    if (!await target.exists()) {
      await target.create(recursive: true);
    }

    final file = File('${target.path}/$fileName');
    await file.writeAsBytes(bytes);
    return file;
  }

  // ---------------------------------------------------------------- workbook

  /// The workbook builder takes its lookup tables as arguments instead of
  /// reading Hive itself: the same rows have to be renderable from a backup
  /// file, and a report that can only be produced from live app state cannot
  /// be checked against anything.
  static List<int> buildBytes(
    List<Map<String, dynamic>> rows,
    ExportPeriod period, {
    List<Map<String, dynamic>>? wallets,
    List<Map<String, dynamic>>? categories,
    double? totalBalance,
  }) {
    final walletList = wallets ?? DatabaseService.getWallets();
    final categoryList = categories ?? DatabaseService.getCategories();

    final excel = Excel.createExcel();
    final ledger = excel['Transaksi'];
    excel.setDefaultSheet('Transaksi');
    if (excel.sheets.containsKey('Sheet1')) excel.delete('Sheet1');

    _fillLedger(ledger, rows, period, walletList, categoryList);
    _fillSummary(
      excel['Ringkasan'],
      rows,
      period,
      walletList,
      categoryList,
      totalBalance ?? DatabaseService.getTotalBalance(),
    );

    return excel.encode() ?? <int>[];
  }

  static const List<String> _headers = [
    'No',
    'Tanggal',
    'Jam',
    'Jenis',
    'Kategori',
    'Wallet',
    'Ke Wallet',
    'Deskripsi',
    'Sumber',
    'Masuk (Rp)',
    'Keluar (Rp)',
  ];

  static void _fillLedger(
    Sheet sheet,
    List<Map<String, dynamic>> rows,
    ExportPeriod period,
    List<Map<String, dynamic>> walletList,
    List<Map<String, dynamic>> categoryList,
  ) {
    _title(sheet, 0, 'Laporan Transaksi MyUang');
    _meta(sheet, 1, 'Periode', period.rangeLabel);
    _meta(sheet, 2, 'Diekspor', DateFormat('d MMM yyyy HH:mm').format(DateTime.now()));
    _meta(sheet, 3, 'Jumlah transaksi', '${rows.length}');

    final headerRow = 5;
    for (var i = 0; i < _headers.length; i++) {
      final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: headerRow));
      cell.value = TextCellValue(_headers[i]);
      cell.cellStyle = CellStyle(
        bold: true,
        fontColorHex: ExcelColor.fromHexString('FF0B0B0B'),
        backgroundColorHex: ExcelColor.fromHexString('FFAFCBEE'),
        horizontalAlign: i == 0 ? HorizontalAlign.Center : HorizontalAlign.Left,
        verticalAlign: VerticalAlign.Center,
      );
    }
    sheet.setRowHeight(headerRow, 26);

    final wallets = {for (final w in walletList) w['id']: w['name']};
    final categories = {for (final c in categoryList) c['id']: c['name']};

    var row = headerRow + 1;
    var number = 0;
    var totalIn = 0.0;
    var totalOut = 0.0;

    for (final tx in rows) {
      final at = _momentOf(tx) ?? DateTime(1970);
      final type = tx['type'] as String? ?? 'expense';
      final amount = (tx['amount'] as num?)?.toDouble() ?? 0;
      final walletName = wallets[tx['walletId']] ?? '-';
      final destination = wallets[tx['destinationWalletId']];
      final category = tx['categoryId'] == null ? '-' : (categories[tx['categoryId']] ?? '-');
      final description = (tx['description'] as String?)?.trim();
      final source = _sourceLabel(tx['sourceApp'] as String?);

      // A transfer leaves one wallet and enters another, and this file has no
      // single wallet it belongs to. Writing it as two lines is the only shape
      // where both money columns stay true, so SUM() over either column is a
      // real figure instead of one that silently drops the movement.
      final legs = <_Leg>[];
      switch (type) {
        case 'income':
          legs.add(_Leg('Pemasukan', walletName, '', category, amount, 0));
        case 'expense':
          legs.add(_Leg('Pengeluaran', walletName, '', category, 0, amount));
        case 'goal_withdraw':
          legs.add(_Leg('Tarik Target', walletName, '', category, amount, 0));
        case 'goal_deposit':
          legs.add(_Leg('Setor Target', walletName, '', category, 0, amount));
        case 'transfer':
          legs.add(_Leg('Transfer Keluar', walletName, destination ?? '-', category, 0, amount));
          legs.add(_Leg('Transfer Masuk', destination ?? '-', walletName, category, amount, 0));
        default:
          legs.add(_Leg(type, walletName, '', category, 0, amount));
      }

      for (final leg in legs) {
        number++;
        totalIn += leg.moneyIn;
        totalOut += leg.moneyOut;

        final values = <CellValue>[
          IntCellValue(number),
          TextCellValue(DateFormat('d MMM yyyy').format(at)),
          TextCellValue(DateFormat('HH:mm').format(at)),
          TextCellValue(leg.label),
          TextCellValue(leg.category),
          TextCellValue(leg.wallet),
          TextCellValue(leg.destination),
          TextCellValue(description == null || description.isEmpty ? '-' : description),
          TextCellValue(source),
        ];

        for (var i = 0; i < values.length; i++) {
          sheet
              .cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row))
              .value = values[i];
        }

        _moneyCell(sheet, 9, row, leg.moneyIn, _incomeColor);
        _moneyCell(sheet, 10, row, leg.moneyOut, _expenseColor);
        row++;
      }
    }

    if (rows.isEmpty) {
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
          .value = TextCellValue('Tidak ada transaksi pada periode ini');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
          .cellStyle = CellStyle(italic: true);
      row++;
    } else {
      final totalStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('FFEAF1FB'),
      );
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
          .value = TextCellValue('TOTAL');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
          .cellStyle = totalStyle;
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 8, rowIndex: row))
          .value = TextCellValue('$number baris');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 8, rowIndex: row))
          .cellStyle = totalStyle;
      _moneyCell(sheet, 9, row, totalIn, _incomeColor, bold: true, background: 'FFEAF1FB');
      _moneyCell(sheet, 10, row, totalOut, _expenseColor, bold: true, background: 'FFEAF1FB');
    }

    const widths = [6.0, 14.0, 8.0, 16.0, 22.0, 18.0, 18.0, 40.0, 16.0, 16.0, 16.0];
    for (var i = 0; i < widths.length; i++) {
      sheet.setColumnWidth(i, widths[i]);
    }
  }

  static void _fillSummary(
    Sheet sheet,
    List<Map<String, dynamic>> rows,
    ExportPeriod period,
    List<Map<String, dynamic>> walletList,
    List<Map<String, dynamic>> categoryList,
    double totalBalance,
  ) {
    _title(sheet, 0, 'Ringkasan Laporan MyUang');
    _meta(sheet, 1, 'Periode', period.rangeLabel);
    _meta(sheet, 2, 'Diekspor', DateFormat('d MMM yyyy HH:mm').format(DateTime.now()));

    var income = 0.0;
    var expense = 0.0;
    var transferVolume = 0.0;
    var goalVolume = 0.0;
    final perCategory = <String, _Bucket>{};
    final perWallet = <String, _Bucket>{};
    final perSource = <String, _Bucket>{};

    final wallets = {for (final w in walletList) w['id']: w['name']};
    final categories = {for (final c in categoryList) c['id']: c['name']};

    for (final tx in rows) {
      final type = tx['type'] as String? ?? 'expense';
      final amount = (tx['amount'] as num?)?.toDouble() ?? 0;
      final categoryName = tx['categoryId'] == null
          ? 'Tanpa kategori'
          : (categories[tx['categoryId']] ?? 'Tanpa kategori');
      final walletName = wallets[tx['walletId']] ?? '-';
      final sourceName = _sourceLabel(tx['sourceApp'] as String?);

      switch (type) {
        case 'income':
          income += amount;
          perCategory.putIfAbsent('$categoryName|Pemasukan', _Bucket.new).add(amount, 0);
          perWallet.putIfAbsent(walletName, _Bucket.new).add(amount, 0);
        case 'expense':
          expense += amount;
          perCategory.putIfAbsent('$categoryName|Pengeluaran', _Bucket.new).add(0, amount);
          perWallet.putIfAbsent(walletName, _Bucket.new).add(0, amount);
        case 'transfer':
          transferVolume += amount;
          perWallet.putIfAbsent(walletName, _Bucket.new).add(0, amount);
          final destination = wallets[tx['destinationWalletId']];
          if (destination != null) {
            perWallet.putIfAbsent(destination, _Bucket.new).add(amount, 0);
          }
        default:
          goalVolume += amount;
      }

      perSource.putIfAbsent(sourceName, _Bucket.new).add(
            type == 'income' || type == 'goal_withdraw' ? amount : 0,
            type == 'expense' || type == 'goal_deposit' ? amount : 0,
          );
    }

    var row = 4;
    row = _blockHeader(sheet, row, 'TOTAL');
    row = _summaryRow(sheet, row, 'Total pemasukan', income, color: _incomeColor);
    row = _summaryRow(sheet, row, 'Total pengeluaran', expense, color: _expenseColor);
    row = _summaryRow(sheet, row, 'Selisih', income - expense);
    row = _summaryRow(sheet, row, 'Transfer antar wallet', transferVolume);
    if (goalVolume > 0) {
      row = _summaryRow(sheet, row, 'Setor / tarik target', goalVolume);
    }
    row = _summaryRow(
      sheet,
      row,
      'Saldo semua wallet saat ini',
      totalBalance,
    );
    row = _countRow(sheet, row, 'Jumlah transaksi', rows.length);

    row += 2;
    row = _blockHeader(sheet, row, 'RINCIAN PER KATEGORI');
    row = _tableHeader(sheet, row, const ['Kategori', 'Jenis', 'Transaksi', 'Total (Rp)']);
    for (final entry in _sorted(perCategory)) {
      final parts = entry.key.split('|');
      row = _textRow(sheet, row, [parts.first, parts.last, '${entry.value.count}']);
      _moneyCell(sheet, 3, row - 1, entry.value.total, null);
    }

    row += 2;
    row = _blockHeader(sheet, row, 'RINCIAN PER WALLET');
    row = _tableHeader(sheet, row, const ['Wallet', 'Masuk (Rp)', 'Keluar (Rp)', 'Selisih (Rp)']);
    for (final entry in _sorted(perWallet)) {
      row = _walletRow(sheet, row, entry.key, entry.value);
    }

    row += 2;
    row = _blockHeader(sheet, row, 'RINCIAN SUMBER');
    row = _tableHeader(sheet, row, const ['Sumber', 'Transaksi', 'Masuk (Rp)', 'Keluar (Rp)']);
    for (final entry in _sorted(perSource)) {
      row = _textRow(sheet, row, [entry.key, '${entry.value.count}']);
      _moneyCell(sheet, 2, row - 1, entry.value.moneyIn, _incomeColor);
      _moneyCell(sheet, 3, row - 1, entry.value.moneyOut, _expenseColor);
    }

    sheet.setColumnWidth(0, 30);
    for (var i = 1; i < 6; i++) {
      sheet.setColumnWidth(i, 18);
    }
  }

  static List<MapEntry<String, _Bucket>> _sorted(Map<String, _Bucket> map) {
    final list = map.entries.toList()
      ..sort((a, b) => b.value.total.compareTo(a.value.total));
    return list;
  }

  static void _title(Sheet sheet, int row, String text) {
    final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row));
    cell.value = TextCellValue(text);
    cell.cellStyle = CellStyle(bold: true, fontSize: 14);
    sheet.setRowHeight(row, 24);
  }

  static void _meta(Sheet sheet, int row, String label, String value) {
    final labelCell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row));
    labelCell.value = TextCellValue(label);
    labelCell.cellStyle = CellStyle(bold: true);

    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value =
        TextCellValue(value);
  }

  static int _blockHeader(Sheet sheet, int row, String text) {
    final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row));
    cell.value = TextCellValue(text);
    cell.cellStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString('FF0B0B0B'),
      backgroundColorHex: ExcelColor.fromHexString('FFAFCBEE'),
    );
    return row + 1;
  }

  static int _tableHeader(Sheet sheet, int row, List<String> labels) {
    for (var i = 0; i < labels.length; i++) {
      final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row));
      cell.value = TextCellValue(labels[i]);
      cell.cellStyle = CellStyle(bold: true, backgroundColorHex: ExcelColor.none);
    }
    return row + 1;
  }

  static int _summaryRow(
    Sheet sheet,
    int row,
    String label,
    double value, {
    int? color,
    bool money = true,
  }) {
    final labelCell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row));
    labelCell.value = TextCellValue(label);
    labelCell.cellStyle = CellStyle(bold: true);

    final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row));
    cell.value = DoubleCellValue(value);
    cell.cellStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString(
          color == null ? 'FF0B0B0B' : color.toRadixString(16).padLeft(8, '0').toUpperCase()),
      numberFormat: money
          ? const CustomNumericNumFormat(formatCode: _moneyFormat)
          : NumFormat.standard_0,
    );
    return row + 1;
  }

  /// A count is an integer, and a `DoubleCellValue` of 5 renders as "5.0" in
  /// every spreadsheet reader.
  static int _countRow(Sheet sheet, int row, String label, int value) {
    final labelCell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row));
    labelCell.value = TextCellValue(label);
    labelCell.cellStyle = CellStyle(bold: true);

    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value =
        IntCellValue(value);
    return row + 1;
  }

  static int _textRow(Sheet sheet, int row, List<String> texts) {
    for (var i = 0; i < texts.length; i++) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row)).value =
          TextCellValue(texts[i]);
    }
    return row + 1;
  }

  static int _walletRow(Sheet sheet, int row, String name, _Bucket bucket) {
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value =
        TextCellValue(name);
    _moneyCell(sheet, 1, row, bucket.moneyIn, _incomeColor);
    _moneyCell(sheet, 2, row, bucket.moneyOut, _expenseColor);
    _moneyCell(sheet, 3, row, bucket.moneyIn - bucket.moneyOut, null);
    return row + 1;
  }

  static void _moneyCell(
    Sheet sheet,
    int column,
    int row,
    double value,
    int? color, {
    bool bold = false,
    String? background,
  }) {
    final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row));
    // Blank rather than 0: a column of zeros reads as "we counted nothing here"
    // when the truth is "this side does not apply to this row".
    cell.value = value == 0 ? TextCellValue('') : DoubleCellValue(value);
    cell.cellStyle = CellStyle(
      bold: bold,
      fontColorHex: ExcelColor.fromHexString(
          color == null ? 'FF0B0B0B' : color.toRadixString(16).padLeft(8, '0').toUpperCase()),
      backgroundColorHex: ExcelColor.fromHexString(background ?? 'none'),
      numberFormat: const CustomNumericNumFormat(formatCode: _moneyFormat),
    );
  }

  static String _sourceLabel(String? packageName) {
    if (packageName == null || packageName.isEmpty) return 'Manual';
    return EWalletCatalog.labelFor(packageName) ?? packageName;
  }
}

class _Leg {
  const _Leg(this.label, this.wallet, this.destination, this.category, this.moneyIn, this.moneyOut);

  final String label;
  final String wallet;
  final String destination;
  final String category;
  final double moneyIn;
  final double moneyOut;
}

class _Bucket {
  int count = 0;
  double moneyIn = 0;
  double moneyOut = 0;

  double get total => moneyIn + moneyOut;

  void add(double income, double expense) {
    count++;
    moneyIn += income;
    moneyOut += expense;
  }
}
