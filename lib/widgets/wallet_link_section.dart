import 'dart:async';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/ewallet_catalog.dart';
import '../services/notif_categories.dart';
import '../services/notification_service.dart';
import '../theme/sanity_theme.dart';

/// Wallet form section: attach this wallet to the e-wallet / bank apps whose
/// notifications should be recorded here.
class WalletLinkSection extends StatefulWidget {
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  const WalletLinkSection({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  State<WalletLinkSection> createState() => _WalletLinkSectionState();
}

class _WalletLinkSectionState extends State<WalletLinkSection> {
  bool? _accessGranted;

  @override
  void initState() {
    super.initState();
    _loadAccess();
  }

  Future<void> _loadAccess() async {
    final granted = await NotificationService.isAccessGranted();
    if (mounted) setState(() => _accessGranted = granted);
  }

  /// Selections are committed as they are tapped, so closing the sheet by
  /// dragging it down can no longer throw the work away.
  void _apply(List<String> next) {
    widget.onChanged(next);
    NotificationService.syncConfig();
  }

  Future<void> _pick() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SanityColors.bone,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(SanityRadius.lg)),
      ),
      builder: (context) => _WalletAppPicker(
        selected: widget.selected,
        onChanged: _apply,
      ),
    );

    // Only ask once something is actually linked; the prompt is a follow-up,
    // never a gate in front of the form.
    if (widget.selected.isNotEmpty) {
      unawaited(_askNotificationPermission());
    }
    _loadAccess();
  }

  /// Android 13+ hides our own "saldo berkurang" alert behind a runtime grant.
  Future<void> _askNotificationPermission() async {
    if (!NotificationService.isSupported) return;
    try {
      if (await Permission.notification.isDenied) {
        await Permission.notification.request();
      }
    } catch (_) {
      // A refused or unavailable prompt changes nothing about the linking.
    }
  }

  @override
  Widget build(BuildContext context) {
    final apps = widget.selected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sambungkan ke Aplikasi E-Wallet',
          style: SanityType.bodySm().copyWith(
            color: SanityColors.body,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: SanitySpacing.md),
        GestureDetector(
          onTap: _pick,
          child: Container(
            padding: const EdgeInsets.all(SanitySpacing.lg),
            decoration: BoxDecoration(
              color: SanityColors.surface,
              borderRadius: SanityRadius.lgAll,
              border: Border.all(color: SanityColors.dividerDark),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: apps.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: SanitySpacing.sm),
                          child: Text(
                            'Belum tersambung',
                            style: TextStyle(color: SanityColors.stone),
                          ),
                        )
                      : Wrap(
                          spacing: SanitySpacing.sm,
                          runSpacing: SanitySpacing.sm,
                          children: apps.map(_chip).toList(),
                        ),
                ),
                const SizedBox(width: SanitySpacing.md),
                const Padding(
                  padding: EdgeInsets.only(top: SanitySpacing.sm),
                  child: Icon(
                    Icons.keyboard_arrow_down,
                    size: 20,
                    color: SanityColors.body,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: SanitySpacing.sm),
        Text(
          apps.isEmpty
              ? 'Notifikasi dari aplikasi terpilih dicatat otomatis ke wallet ini.'
              : '${apps.length} aplikasi tersambung. Ketuk chip untuk melepas.',
          style: const TextStyle(color: SanityColors.stone, fontSize: 12, height: 1.4),
        ),
        const SizedBox(height: SanitySpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(Icons.ios_share, size: 13, color: SanityColors.stone),
            ),
            const SizedBox(width: SanitySpacing.sm),
            Expanded(
              child: Text(
                apps.isEmpty
                    ? 'Tanpa sambungan di atas, struk yang dikirim lewat tombol '
                        'Bagikan tetap masuk ke daftar menunggu.'
                    : 'Struk yang dikirim lewat tombol Bagikan dari aplikasi ini '
                        'langsung tercatat ke wallet ini.',
                style: const TextStyle(color: SanityColors.stone, fontSize: 12, height: 1.4),
              ),
            ),
          ],
        ),
        if (apps.isNotEmpty) ...[
          const SizedBox(height: SanitySpacing.sm),
          Wrap(
            spacing: SanitySpacing.sm,
            children: [
              if (_unsupported.isNotEmpty)
                TextButton.icon(
                  onPressed: _unlinkUnsupported,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: SanitySpacing.sm),
                  ),
                  icon: const Icon(Icons.cleaning_services_outlined,
                      size: 16, color: SanityColors.link),
                  label: Text(
                    'Bersihkan ${_unsupported.length} tidak didukung',
                    style: const TextStyle(color: SanityColors.link, fontSize: 12),
                  ),
                ),
              TextButton.icon(
                onPressed: _unlinkAll,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: SanitySpacing.sm),
                ),
                icon: const Icon(Icons.link_off, size: 16, color: SanityColors.danger),
                label: const Text(
                  'Lepas semua',
                  style: TextStyle(color: SanityColors.danger, fontSize: 12),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: SanitySpacing.md),
        _accessRow(),
      ],
    );
  }

  void _unlinkAll() {
    _apply(const []);
  }

  /// Drops the links left over from when the picker offered every installed
  /// app, keeping the ones this app actually captures. Unlinking is the whole
  /// point here, so it is offered as one action rather than a hundred taps.
  void _unlinkUnsupported() {
    _apply(
      widget.selected.where(EWalletCatalog.supports).toList(),
    );
  }

  List<String> get _unsupported =>
      widget.selected.where((p) => !EWalletCatalog.supports(p)).toList();

  /// A removable token. The whole chip is the target, not just the cross:
  /// a 14px glyph is not a tap target, and a near miss lands on the card
  /// behind it, which opens the picker instead of unlinking.
  Widget _chip(String packageName) {
    final label = _chipLabel(packageName);

    return Semantics(
      button: true,
      label: 'Lepas $label',
      child: GestureDetector(
        // Opaque so this wins the gesture over the card's own onTap.
        behavior: HitTestBehavior.opaque,
        onTap: () {
          final next = List<String>.from(widget.selected)..remove(packageName);
          _apply(next);
        },
        child: Container(
          padding: const EdgeInsets.only(
            left: SanitySpacing.md, right: SanitySpacing.sm, top: 8, bottom: 8),
          decoration: BoxDecoration(
            color: SanityColors.primary,
            borderRadius: SanityRadius.fullAll,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Capped so a long package name ellipsises instead of running
              // past the edge of the card.
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 168),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: SanityColors.onPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: SanitySpacing.xs),
              const Icon(Icons.close, size: 15, color: SanityColors.onPrimary),
            ],
          ),
        ),
      ),
    );
  }

  /// Catalogue names for the apps we capture, and a readable fallback for the
  /// rest. Links made before the catalogue was narrowed are still listed —
  /// otherwise there would be no way to remove them — and those carry raw
  /// package names, which are too long for a chip and say nothing to a user.
  String _chipLabel(String packageName) {
    final known = EWalletCatalog.labelFor(packageName);
    if (known != null) return known;

    final parts = packageName.split('.');
    var last = parts.isNotEmpty ? parts.last : packageName;
    if (RegExp(r'^v\d+$').hasMatch(last) && parts.length > 1) {
      last = parts[parts.length - 2];
    }
    // WebAPKs are named after a hash, so there is nothing to show.
    if (last.isEmpty || RegExp(r'^[0-9a-f]{8,}$').hasMatch(last)) {
      return 'Aplikasi web';
    }
    return last[0].toUpperCase() + last.substring(1);
  }

  Widget _accessRow() {
    if (_accessGranted == null) return const SizedBox.shrink();

    if (_accessGranted!) {
      return Row(
        children: [
          const Icon(Icons.check_circle_outline, size: 16, color: SanityColors.success),
          const SizedBox(width: SanitySpacing.sm),
          const Expanded(
            child: Text(
              'Akses notifikasi aktif',
              style: TextStyle(color: SanityColors.body, fontSize: 12),
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(SanitySpacing.md),
      decoration: BoxDecoration(
        color: SanityColors.warning.withValues(alpha: 0.12),
        borderRadius: SanityRadius.lgAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 16, color: SanityColors.warning),
          const SizedBox(width: SanitySpacing.sm),
          const Expanded(
            child: Text(
              'Akses notifikasi belum aktif. Tanpa itu tidak ada notifikasi yang bisa dibaca.',
              style: TextStyle(color: SanityColors.body, fontSize: 12, height: 1.4),
            ),
          ),
          const SizedBox(width: SanitySpacing.sm),
          TextButton(
            onPressed: () async {
              await NotificationService.openAccessSettings();
              _loadAccess();
            },
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: SanitySpacing.sm),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Aktifkan', style: TextStyle(color: SanityColors.warning, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _WalletAppPicker extends StatefulWidget {
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  const _WalletAppPicker({required this.selected, required this.onChanged});

  @override
  State<_WalletAppPicker> createState() => _WalletAppPickerState();
}

class _WalletAppPickerState extends State<_WalletAppPicker> {
  final TextEditingController _search = TextEditingController();
  late List<String> _selected;
  List<LinkedApp> _apps = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _selected = List<String>.from(widget.selected);
    _load();
  }

  Future<void> _load() async {
    final installed = await NotificationService.installedApps();
    if (!mounted) return;
    setState(() {
      // The curated apps, plus anything already linked. Without the second
      // condition a link made before the catalogue was narrowed would not
      // appear in this list at all, leaving no way to undo it.
      _apps = installed
          .where((app) =>
              EWalletCatalog.supports(app.packageName) ||
              widget.selected.contains(app.packageName))
          .toList();
      _loading = false;
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggle(String packageName) {
    setState(() {
      if (_selected.contains(packageName)) {
        _selected.remove(packageName);
      } else {
        _selected.add(packageName);
      }
    });
    widget.onChanged(List<String>.from(_selected));
  }

  /// "Pilih semua" applies to what the search is showing, so a query can be
  /// used to narrow a bulk selection down to, say, only the banks.
  void _toggleAll(List<LinkedApp> visible) {
    final packages = visible.map((app) => app.packageName).toList();
    final allSelected = packages.every(_selected.contains);

    setState(() {
      if (allSelected) {
        _selected.removeWhere(packages.contains);
      } else {
        for (final packageName in packages) {
          if (!_selected.contains(packageName)) _selected.add(packageName);
        }
      }
    });
    widget.onChanged(List<String>.from(_selected));
  }

  List<LinkedApp> get _filtered {
    final query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return _apps;
    return _apps
        .where((app) =>
            app.label.toLowerCase().contains(query) ||
            app.packageName.toLowerCase().contains(query))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final allSelected =
        filtered.isNotEmpty && filtered.every((app) => _selected.contains(app.packageName));

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: SanitySpacing.md),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: SanityColors.dividerDark,
                borderRadius: SanityRadius.fullAll,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SanitySpacing.lg, SanitySpacing.lg, SanitySpacing.lg, SanitySpacing.sm),
              child: Row(
                children: [
                  Expanded(child: Text('Pilih Aplikasi', style: SanityType.headingMd())),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: SanitySpacing.md),
                    ),
                    child: const Text(
                      'Selesai',
                      style: TextStyle(
                        color: SanityColors.link,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: SanitySpacing.lg),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: SanitySpacing.lg),
                decoration: BoxDecoration(
                  color: SanityColors.canvas,
                  borderRadius: SanityRadius.lgAll,
                ),
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: SanityColors.ink),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    filled: false,
                    hintText: 'Cari aplikasi...',
                    hintStyle: TextStyle(color: SanityColors.stone),
                    icon: Icon(Icons.search, size: 18, color: SanityColors.stone),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SanitySpacing.lg, SanitySpacing.md, SanitySpacing.lg, 0),
              child: Row(
                children: [
                  Text(
                    '${_selected.length} dipilih',
                    style: TextStyle(
                      color: _selected.isEmpty ? SanityColors.stone : SanityColors.link,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  if (filtered.isNotEmpty)
                    TextButton.icon(
                      onPressed: () => _toggleAll(filtered),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: SanitySpacing.sm),
                      ),
                      icon: Icon(
                        allSelected ? Icons.remove_done : Icons.done_all,
                        size: 16,
                        color: SanityColors.link,
                      ),
                      label: Text(
                        allSelected ? 'Kosongkan' : 'Pilih semua',
                        style: const TextStyle(color: SanityColors.link, fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(color: SanityColors.dividerDark, height: SanitySpacing.lg),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: SanityColors.primary, strokeWidth: 2),
                    )
                  : filtered.isEmpty
                      ? const Center(
                          child: Text(
                            'Tidak ada aplikasi yang cocok',
                            style: TextStyle(color: SanityColors.stone),
                          ),
                        )
                      : ListView(
                          controller: scrollController,
                          padding: const EdgeInsets.only(bottom: SanitySpacing.xl),
                          children: filtered.map(_tile).toList(),
                        ),
            ),
          ],
        );
      },
    );
  }

  Widget _tile(LinkedApp app) {
    final checked = _selected.contains(app.packageName);
    final label = EWalletCatalog.labelFor(app.packageName) ?? app.label;
    final supported = EWalletCatalog.supports(app.packageName);

    return ListTile(
      onTap: () => _toggle(app.packageName),
      // The checkbox is decoration only. A live Checkbox inside a tappable
      // ListTile fires both handlers, so the row toggles twice and appears
      // to do nothing at all.
      leading: IgnorePointer(
        child: Checkbox(
          value: checked,
          onChanged: (_) {},
          activeColor: SanityColors.primary,
          side: const BorderSide(color: SanityColors.stone),
        ),
      ),
      title: Text(label, style: const TextStyle(color: SanityColors.ink, fontSize: 14)),
      subtitle: Text(
        // Only listed because it is already linked. Say so, otherwise the row
        // looks like a capture source when it is really just something to undo.
        supported
            ? '${NotifCategories.nameFor(app.packageName, 'income')} · '
                '${NotifCategories.nameFor(app.packageName, 'expense')}'
            : 'Tidak lagi didukung — ketuk untuk melepas',
        style: TextStyle(
          color: supported ? SanityColors.stone : SanityColors.warning,
          fontSize: 11,
        ),
      ),
    );
  }
}
