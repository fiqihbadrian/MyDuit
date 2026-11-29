import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import 'services/excel_export.dart';
import 'theme/sanity_theme.dart';

/// Picks a period, shows what that period contains, then writes the workbook.
///
/// The count and the totals are recomputed on every choice rather than after
/// the fact, because "export" is the one action here that cannot be undone — a
/// user who asked for September and got everything has no way to tell until
/// they open the file.
class ExportExcelPage extends StatefulWidget {
  const ExportExcelPage({super.key});

  @override
  State<ExportExcelPage> createState() => _ExportExcelPageState();
}

enum _Mode { all, month, year, range }

class _ExportExcelPageState extends State<ExportExcelPage> {
  static const List<String> _monthNames = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  _Mode _mode = _Mode.all;
  DateTime? _month;
  DateTime? _year;
  DateTimeRange? _range;
  bool _busy = false;

  List<DateTime> get _months => ExcelExporter.monthsWithData();
  List<DateTime> get _years => ExcelExporter.yearsWithData();

  ExportPeriod? get _period {
    switch (_mode) {
      case _Mode.all:
        return const ExportPeriod(label: 'Semua Data');
      case _Mode.month:
        if (_month == null) return null;
        final from = DateTime(_month!.year, _month!.month);
        final to = DateTime(_month!.year, _month!.month + 1, 0, 23, 59, 59);
        return ExportPeriod(
          label: '${_monthNames[_month!.month - 1]} ${_month!.year}',
          from: from,
          to: to,
        );
      case _Mode.year:
        if (_year == null) return null;
        return ExportPeriod(
          label: 'Tahun ${_year!.year}',
          from: DateTime(_year!.year),
          to: DateTime(_year!.year, 12, 31, 23, 59, 59),
        );
      case _Mode.range:
        if (_range == null) return null;
        return ExportPeriod(
          label: 'Rentang Tanggal',
          from: DateTime(_range!.start.year, _range!.start.month, _range!.start.day),
          to: DateTime(_range!.end.year, _range!.end.month, _range!.end.day, 23, 59, 59),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final period = _period;
    final rows = period == null ? const <Map<String, dynamic>>[] : ExcelExporter.transactionsIn(period);

    return Scaffold(
      backgroundColor: SanityColors.canvas,
      appBar: AppBar(
        title: const Text('Export ke Excel', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(SanitySpacing.lg),
        children: [
          _sectionLabel('Pilih periode'),
          const SizedBox(height: SanitySpacing.md),
          _modeSelector(),
          const SizedBox(height: SanitySpacing.lg),
          _periodDetail(),
          const SizedBox(height: SanitySpacing.lg),
          _preview(rows),
          const SizedBox(height: SanitySpacing.lg),
          _columnsNote(),
          const SizedBox(height: SanitySpacing.md),
          _destinationNote(),
          const SizedBox(height: SanitySpacing.xl),
          _saveButton(period, rows.length),
          const SizedBox(height: SanitySpacing.md),
          _shareButton(period, rows.length),
          const SizedBox(height: SanitySpacing.lg),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(
        text,
        style: const TextStyle(
          color: SanityColors.stone,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      );

  Widget _modeSelector() {
    // Four tiles across 360dp leave ~76dp each, and Poppins is wide enough
    // that "Per Tahun" ellipsises there. The section heading already says
    // "periode", so the prefix is redundant anyway.
    const modes = <(_Mode, String, IconData)>[
      (_Mode.all, 'Semua', Icons.all_inclusive),
      (_Mode.month, 'Bulan', Icons.calendar_month_outlined),
      (_Mode.year, 'Tahun', Icons.event_note_outlined),
      (_Mode.range, 'Rentang', Icons.date_range_outlined),
    ];

    return Row(
      children: [
        for (var i = 0; i < modes.length; i++) ...[
          if (i > 0) const SizedBox(width: SanitySpacing.sm),
          Expanded(
            child: _modeTile(modes[i].$1, modes[i].$2, modes[i].$3),
          ),
        ],
      ],
    );
  }

  Widget _modeTile(_Mode mode, String label, IconData icon) {
    final selected = _mode == mode;
    return GestureDetector(
      onTap: () => setState(() => _mode = mode),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: SanitySpacing.md),
        decoration: BoxDecoration(
          color: selected ? SanityColors.primary : SanityColors.surface,
          borderRadius: SanityRadius.lgAll,
          border: Border.all(
            color: selected ? SanityColors.primary : SanityColors.dividerDark,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? SanityColors.onPrimary : SanityColors.body,
            ),
            const SizedBox(height: SanitySpacing.xs),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? SanityColors.onPrimary : SanityColors.body,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _periodDetail() {
    switch (_mode) {
      case _Mode.all:
        return _hint('Seluruh transaksi akan ikut diekspor.');
      case _Mode.month:
        final months = _months;
        if (months.isEmpty) return _hint('Belum ada transaksi untuk dipilih.');
        return _optionGrid(
          options: months,
          selected: _month,
          labelOf: (d) => '${_monthNames[d.month - 1]} ${d.year}',
          onPick: (d) => setState(() => _month = d),
        );
      case _Mode.year:
        final years = _years;
        if (years.isEmpty) return _hint('Belum ada transaksi untuk dipilih.');
        return _optionGrid(
          options: years,
          selected: _year,
          labelOf: (d) => '${d.year}',
          onPick: (d) => setState(() => _year = d),
        );
      case _Mode.range:
        return _rangePicker();
    }
  }

  Widget _hint(String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(SanitySpacing.lg),
        decoration: BoxDecoration(
          color: SanityColors.surface,
          borderRadius: SanityRadius.lgAll,
        ),
        child: Text(
          text,
          style: const TextStyle(color: SanityColors.body, fontSize: 13, height: 1.4),
        ),
      );

  Widget _optionGrid({
    required List<DateTime> options,
    required DateTime? selected,
    required String Function(DateTime) labelOf,
    required void Function(DateTime) onPick,
  }) {
    return Wrap(
      spacing: SanitySpacing.sm,
      runSpacing: SanitySpacing.sm,
      children: [
        for (final option in options)
          GestureDetector(
            onTap: () => onPick(option),
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: SanitySpacing.lg,
                vertical: SanitySpacing.sm + SanitySpacing.xxs,
              ),
              decoration: BoxDecoration(
                color: selected == option ? SanityColors.primary : SanityColors.surface,
                borderRadius: SanityRadius.fullAll,
                border: Border.all(
                  color: selected == option ? SanityColors.primary : SanityColors.dividerDark,
                ),
              ),
              child: Text(
                labelOf(option),
                style: TextStyle(
                  color: selected == option ? SanityColors.onPrimary : SanityColors.body,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _rangePicker() {
    final format = DateFormat('d MMM yyyy');
    return Row(
      children: [
        Expanded(
          child: _rangeField(
            label: 'Dari',
            value: _range == null ? 'Pilih tanggal' : format.format(_range!.start),
            onTap: () async {
              final picked = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2015),
                lastDate: DateTime.now().add(const Duration(days: 1)),
                initialDateRange: _range,
                helpText: 'Pilih rentang tanggal',
                saveText: 'Pilih',
              );
              if (picked != null) setState(() => _range = picked);
            },
          ),
        ),
        const SizedBox(width: SanitySpacing.md),
        Expanded(
          child: _rangeField(
            label: 'Sampai',
            value: _range == null ? 'Pilih tanggal' : format.format(_range!.end),
            onTap: () async {
              final picked = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2015),
                lastDate: DateTime.now().add(const Duration(days: 1)),
                initialDateRange: _range,
                helpText: 'Pilih rentang tanggal',
                saveText: 'Pilih',
              );
              if (picked != null) setState(() => _range = picked);
            },
          ),
        ),
      ],
    );
  }

  Widget _rangeField({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(SanitySpacing.md),
        decoration: BoxDecoration(
          color: SanityColors.surface,
          borderRadius: SanityRadius.lgAll,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: SanityColors.stone, fontSize: 11)),
            const SizedBox(height: SanitySpacing.xxs),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: const TextStyle(
                  color: SanityColors.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _preview(List<Map<String, dynamic>> rows) {
    var income = 0.0;
    var expense = 0.0;
    for (final tx in rows) {
      final amount = (tx['amount'] as num?)?.toDouble() ?? 0;
      if (tx['type'] == 'income') income += amount;
      if (tx['type'] == 'expense') expense += amount;
    }

    final empty = rows.isEmpty;
    return Container(
      padding: const EdgeInsets.all(SanitySpacing.lg),
      decoration: BoxDecoration(
        color: SanityColors.surface,
        borderRadius: SanityRadius.lgAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                empty ? Icons.info_outline : Icons.table_chart_outlined,
                size: 18,
                color: empty ? SanityColors.warning : SanityColors.primary,
              ),
              const SizedBox(width: SanitySpacing.sm),
              Expanded(
                child: Text(
                  empty ? 'Tidak ada transaksi pada periode ini' : '${rows.length} transaksi siap diekspor',
                  style: const TextStyle(
                    color: SanityColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (!empty) ...[
            const SizedBox(height: SanitySpacing.md),
            Row(
              children: [
                Expanded(child: _previewStat('Masuk', income, SanityColors.success)),
                Expanded(child: _previewStat('Keluar', expense, SanityColors.danger)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _previewStat(String label, double value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: SanityColors.stone, fontSize: 11)),
        const SizedBox(height: SanitySpacing.xxs),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'Rp ${NumberFormat('#,##0').format(value)}',
            maxLines: 1,
            style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _columnsNote() {
    return Container(
      padding: const EdgeInsets.all(SanitySpacing.md),
      decoration: BoxDecoration(
        color: SanityColors.surface,
        borderRadius: SanityRadius.lgAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.grid_on_outlined, size: 16, color: SanityColors.stone),
          const SizedBox(width: SanitySpacing.sm),
          const Expanded(
            child: Text(
              'File berisi 2 sheet. "Transaksi" berisi kolom: No, Tanggal, Jam, Jenis, '
              'Kategori, Wallet, Ke Wallet, Deskripsi, Sumber, Masuk (Rp), Keluar (Rp). '
              '"Ringkasan" berisi total masuk, keluar, dan rincian per kategori, wallet, '
              'serta sumber notifikasi.',
              style: TextStyle(color: SanityColors.body, fontSize: 12, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _destinationNote() {
    return Container(
      padding: const EdgeInsets.all(SanitySpacing.md),
      decoration: BoxDecoration(
        color: SanityColors.surface,
        borderRadius: SanityRadius.lgAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.folder_outlined, size: 16, color: SanityColors.stone),
          const SizedBox(width: SanitySpacing.sm),
          const Expanded(
            child: Text(
              'Lokasi file kamu pilih sendiri — Downloads, Google Drive, kartu SD, '
              'atau folder lain. Nama file juga bisa diubah sebelum disimpan.',
              style: TextStyle(color: SanityColors.body, fontSize: 12, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _saveButton(ExportPeriod? period, int count) {
    final ready = period != null && count > 0 && !_busy;
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: ready ? () => _save(period) : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: SanityColors.primary,
          disabledBackgroundColor: SanityColors.surface,
          padding: const EdgeInsets.symmetric(vertical: SanitySpacing.lg),
        ),
        icon: _busy
            ? const SizedBox(
                height: 16,
                width: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: SanityColors.onPrimary,
                ),
              )
            : Icon(
                Icons.save_alt,
                size: 18,
                color: ready ? SanityColors.onPrimary : SanityColors.stone,
              ),
        label: Text(
          'Pilih lokasi & simpan',
          style: TextStyle(
            color: ready ? SanityColors.onPrimary : SanityColors.stone,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  Widget _shareButton(ExportPeriod? period, int count) {
    final ready = period != null && count > 0 && !_busy;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: ready ? () => _share(period) : null,
        style: OutlinedButton.styleFrom(
          foregroundColor: SanityColors.ink,
          side: BorderSide(
            color: ready ? SanityColors.dividerDark : SanityColors.surface,
          ),
          padding: const EdgeInsets.symmetric(vertical: SanitySpacing.lg),
        ),
        icon: const Icon(Icons.share_outlined, size: 18),
        label: const Text(
          'Bagikan langsung',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
    );
  }

  /// Builds the workbook, keeps a private copy for the share sheet, then opens
  /// the system folder picker.
  ///
  /// The private copy is written first on purpose: if the user backs out of the
  /// picker they still have a file they can share, and "Bagikan" in the result
  /// dialog keeps working even when the chosen folder is on a cloud provider
  /// that hands back a URI we cannot re-open.
  Future<void> _save(ExportPeriod period) async {
    setState(() => _busy = true);
    try {
      final bytes = ExcelExporter.bytesFor(period);
      final name = ExcelExporter.defaultFileName(period);
      final kept = await ExcelExporter.exportToPrivateStorage(period, bytes);

      // The system picker writes the bytes itself, so the file never passes
      // through a path we would have to be granted access to.
      final chosen = await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan laporan Excel',
        fileName: name,
        type: FileType.custom,
        allowedExtensions: const ['xlsx'],
        bytes: Uint8List.fromList(bytes),
      );

      if (!mounted) return;
      setState(() => _busy = false);

      if (chosen == null || chosen.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Penyimpanan dibatalkan. File tetap bisa dibagikan.'),
            backgroundColor: SanityColors.surface,
          ),
        );
        await _showDone(kept, savedName: null);
        return;
      }

      await _showDone(kept, savedName: _fileNameOf(chosen));
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      _fail(error);
    }
  }

  Future<void> _share(ExportPeriod period) async {
    setState(() => _busy = true);
    try {
      final bytes = ExcelExporter.bytesFor(period);
      final result = await ExcelExporter.exportToPrivateStorage(period, bytes);
      if (!mounted) return;
      setState(() => _busy = false);
      await _shareFile(result.file.path);
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      _fail(error);
    }
  }

  void _fail(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Export gagal: $error'),
        backgroundColor: SanityColors.danger,
      ),
    );
  }

  /// The picker returns the file name the user ended up with, which is not
  /// always the one we suggested — showing our own name back would hide a
  /// rename.
  static String _fileNameOf(String path) {
    final parts = path.split('/');
    return parts.isEmpty ? path : parts.last;
  }

  Future<void> _shareFile(String path) {
    return Share.shareXFiles(
      [XFile(path, mimeType: _xlsxMime)],
      subject: 'Laporan Transaksi MyUang',
    );
  }

  Future<void> _showDone(ExcelExportResult result, {String? savedName}) {
    final saved = savedName != null;
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: SanityColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: SanityRadius.lgAll),
        title: Text(saved ? 'File disimpan' : 'Export selesai'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              saved
                  ? '${result.count} transaksi tersimpan sebagai:'
                  : '${result.count} transaksi ditulis ke file Excel.',
              style: const TextStyle(color: SanityColors.body, height: 1.5),
            ),
            if (saved) ...[
              const SizedBox(height: SanitySpacing.sm),
              Text(
                savedName,
                style: const TextStyle(
                  color: SanityColors.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: SanitySpacing.md),
            Text(
              'Salinan tambahan ada di folder aplikasi supaya tombol Bagikan '
              'selalu bisa dipakai.',
              style: const TextStyle(
                color: SanityColors.stone,
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup', style: TextStyle(color: SanityColors.body)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _shareFile(result.file.path);
            },
            style: ElevatedButton.styleFrom(backgroundColor: SanityColors.primary),
            child: const Text(
              'Bagikan',
              style: TextStyle(color: SanityColors.onPrimary, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  static const String _xlsxMime =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
}
