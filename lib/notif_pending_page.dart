import 'dart:io';

import 'package:flutter/material.dart';

import 'add_transaction_page.dart';
import 'services/notification_service.dart';
import 'theme/sanity_theme.dart';

/// Notifications the listener could not turn into a transaction on its own,
/// usually because the amount was missing from the alert.
class NotifPendingPage extends StatefulWidget {
  const NotifPendingPage({super.key});

  @override
  State<NotifPendingPage> createState() => _NotifPendingPageState();
}

class _NotifPendingPageState extends State<NotifPendingPage> {
  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  List<DetectedNotif> items = [];
  bool _accessGranted = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final granted = await NotificationService.isAccessGranted();
    if (!mounted) return;
    setState(() {
      items = NotificationService.pendingList();
      _accessGranted = granted;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SanityColors.canvas,
      appBar: AppBar(
        title: const Text('Transaksi Tertunda', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: SanityColors.primary, strokeWidth: 2))
          : Column(
              children: [
                if (!_accessGranted) _accessBanner(),
                Expanded(child: items.isEmpty ? _emptyState() : _list()),
              ],
            ),
    );
  }

  Widget _accessBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        SanitySpacing.lg, SanitySpacing.lg, SanitySpacing.lg, 0),
      padding: const EdgeInsets.all(SanitySpacing.lg),
      decoration: BoxDecoration(
        color: SanityColors.warning.withValues(alpha: 0.12),
        borderRadius: SanityRadius.lgAll,
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 18, color: SanityColors.warning),
          const SizedBox(width: SanitySpacing.md),
          const Expanded(
            child: Text(
              'Akses notifikasi belum aktif, jadi tidak ada notifikasi yang bisa dibaca.',
              style: TextStyle(color: SanityColors.body, fontSize: 12, height: 1.4),
            ),
          ),
          TextButton(
            onPressed: () async {
              await NotificationService.openAccessSettings();
              _load();
            },
            child: const Text('Aktifkan', style: TextStyle(color: SanityColors.warning)),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(SanitySpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.inbox_outlined, size: 48, color: SanityColors.stone),
            const SizedBox(height: SanitySpacing.lg),
            Text('Tidak ada transaksi tertunda', style: SanityType.bodyLg()),
            const SizedBox(height: SanitySpacing.sm),
            const Text(
              'Notifikasi e-wallet yang nominalnya tidak terbaca, dan struk yang '
              'kamu bagikan ke MyUang, akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: SanityColors.stone, fontSize: 13, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list() {
    return ListView.separated(
      padding: const EdgeInsets.all(SanitySpacing.lg),
      itemCount: items.length,
      separatorBuilder: (context, index) => const SizedBox(height: SanitySpacing.md),
      itemBuilder: (context, index) => _card(items[index]),
    );
  }

  Widget _card(DetectedNotif item) {
    final isIncome = item.type == 'income';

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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: SanitySpacing.sm, vertical: 3),
                decoration: BoxDecoration(
                  color: SanityColors.canvas,
                  borderRadius: SanityRadius.smAll,
                ),
                child: Text(
                  item.appLabel.isEmpty ? item.packageName : item.appLabel,
                  style: const TextStyle(color: SanityColors.body, fontSize: 11),
                ),
              ),
              const SizedBox(width: SanitySpacing.sm),
              Text(
                isIncome ? 'Masuk' : 'Keluar',
                style: TextStyle(
                  color: isIncome ? SanityColors.success : SanityColors.danger,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                _formatTime(item.postedAt),
                style: const TextStyle(color: SanityColors.stone, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: SanitySpacing.md),
          Text(
            item.title.isEmpty ? item.label : item.title,
            style: const TextStyle(
              color: SanityColors.ink, fontSize: 14, fontWeight: FontWeight.w600),
          ),
          if (item.body.isNotEmpty) ...[
            const SizedBox(height: SanitySpacing.xs),
            Text(
              item.body,
              style: const TextStyle(color: SanityColors.body, fontSize: 12, height: 1.4),
            ),
          ],
          if (item.imagePath != null) ...[
            const SizedBox(height: SanitySpacing.md),
            _receipt(item.imagePath!),
          ],
          const SizedBox(height: SanitySpacing.md),
          Row(
            children: [
              // A share from an app that is not linked yet still has its amount
              // read; saying "nominal tidak terbaca" about it would send the
              // user hunting for a number that is already on screen.
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (item.hasAmount)
                      Text(
                        'Rp ${_formatNumber(item.amount!)}',
                        style: TextStyle(
                          color: isIncome ? SanityColors.success : SanityColors.danger,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    Text(
                      item.hasAmount ? 'Belum ada wallet tujuan' : 'Nominal tidak terbaca',
                      style: TextStyle(
                        color: SanityColors.warning.withValues(alpha: 0.9), fontSize: 11),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => _dismiss(item),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Abaikan', style: TextStyle(color: SanityColors.stone, fontSize: 13)),
              ),
              const SizedBox(width: SanitySpacing.sm),
              TextButton(
                onPressed: () => _record(item),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Catat',
                  style: TextStyle(color: SanityColors.link, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The receipt as sent, so the amount can be read off it instead of the user
  /// having to go back to the wallet app to look.
  Widget _receipt(String path) {
    return ClipRRect(
      borderRadius: SanityRadius.lgAll,
      child: Image.file(
        File(path),
        height: 160,
        width: double.infinity,
        fit: BoxFit.cover,
        // A file the user deleted from under us is not an error worth a red
        // box in the middle of the list.
        errorBuilder: (context, error, stack) => Container(
          height: 48,
          alignment: Alignment.center,
          color: SanityColors.canvas,
          child: const Text(
            'Gambar struk tidak ditemukan',
            style: TextStyle(color: SanityColors.stone, fontSize: 12),
          ),
        ),
      ),
    );
  }

  Future<void> _record(DetectedNotif item) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionPage(
          initialWalletId: item.walletId,
          initialType: item.type,
          initialAmount: item.amount,
          initialDescription: item.label,
          initialCategoryId: item.categoryId,
          initialAttachmentPath: item.imagePath,
        ),
      ),
    );

    if (saved == true) {
      await NotificationService.removePending(item.id);
      await _load();
    }
  }

  Future<void> _dismiss(DetectedNotif item) async {
    await NotificationService.removePending(item.id);
    await _load();
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(time.year, time.month, time.day);
    final clock = '${_two(time.hour)}:${_two(time.minute)}';

    if (day == today) return 'Hari ini, $clock';
    if (day == today.subtract(const Duration(days: 1))) return 'Kemarin, $clock';
    return '${time.day} ${_months[time.month - 1]} ${time.year}, $clock';
  }

  String _two(int value) => value.toString().padLeft(2, '0');

  String _formatNumber(double number) {
    return number.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }
}
