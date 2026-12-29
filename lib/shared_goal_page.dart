import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'services/app_strings.dart';
import 'services/shared_ledger.dart';
import 'services/shared_sync.dart';
import 'theme/sanity_theme.dart';

String formatRupiah(num number) {
  return number.toStringAsFixed(0).replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]}.',
      );
}

String _shortDate(DateTime d) {
  final l = d.toLocal();
  final hh = l.hour.toString().padLeft(2, '0');
  final mm = l.minute.toString().padLeft(2, '0');
  return '${l.day} ${AppStrings.getMonthName(l.month)} $hh:$mm';
}

/// Dialog "Bikin tabungan bareng". Mengembalikan true kalau berhasil.
Future<bool?> showCreateSharedDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (_) => const _CreateSharedDialog(),
  );
}

/// Dialog "Gabung pakai kode". Mengembalikan true kalau berhasil.
Future<bool?> showJoinSharedDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (_) => const _JoinSharedDialog(),
  );
}

// ---------------------------------------------------------------- dialogs

InputDecoration _fieldDecoration(String label, {String? hint}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: const TextStyle(color: SanityColors.body),
    hintStyle: const TextStyle(color: SanityColors.stone),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: SanityColors.dividerDark),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: SanityColors.primary),
    ),
  );
}

class _CreateSharedDialog extends StatefulWidget {
  const _CreateSharedDialog();

  @override
  State<_CreateSharedDialog> createState() => _CreateSharedDialogState();
}

class _CreateSharedDialogState extends State<_CreateSharedDialog> {
  final _name = TextEditingController(text: SharedLedger.myLabel());
  final _goal = TextEditingController();
  final _target = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _goal.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final label = _name.text.trim();
    final name = _goal.text.trim();
    final target = double.tryParse(
            _target.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
        0;
    if (label.isEmpty) {
      setState(() => _error = AppStrings.sharedNameEmpty);
      return;
    }
    if (name.isEmpty) {
      setState(() => _error = AppStrings.sharedGoalNameEmpty);
      return;
    }
    if (target <= 0) {
      setState(() => _error = AppStrings.sharedTargetEmpty);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final goal = await SharedSync.createGoal(
        name: name,
        target: target,
        label: label,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
      // Tampilkan kodenya di layar berikutnya (detail) — tidak perlu snacbar.
      debugPrint('shared goal dibuat: ${goal.inviteCode}');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is SharedSyncException ? e.message : AppStrings.sharedSyncFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: SanityColors.surfaceCard,
      title: Text(
        AppStrings.sharedCreateTitle,
        style: const TextStyle(
            color: SanityColors.ink, fontSize: 18, fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _goal,
              autofocus: true,
              style: const TextStyle(color: SanityColors.ink),
              decoration: _fieldDecoration(AppStrings.sharedGoalName,
                  hint: AppStrings.sharedGoalNameHint),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _target,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(color: SanityColors.ink),
              decoration: _fieldDecoration(AppStrings.sharedTarget),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              style: const TextStyle(color: SanityColors.ink),
              decoration: _fieldDecoration(AppStrings.sharedYourName,
                  hint: AppStrings.sharedYourNameHint),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: const TextStyle(color: SanityColors.danger, fontSize: 12)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: Text(AppStrings.cancel,
              style: const TextStyle(color: SanityColors.body)),
        ),
        ElevatedButton(
          onPressed: _busy ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: SanityColors.primary,
            foregroundColor: SanityColors.onPrimary,
          ),
          child: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: SanityColors.onPrimary),
                )
              : Text(AppStrings.sharedCreateButton,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

class _JoinSharedDialog extends StatefulWidget {
  const _JoinSharedDialog();

  @override
  State<_JoinSharedDialog> createState() => _JoinSharedDialogState();
}

class _JoinSharedDialogState extends State<_JoinSharedDialog> {
  final _code = TextEditingController();
  final _name = TextEditingController(text: SharedLedger.myLabel());
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _code.text.trim().toUpperCase();
    final label = _name.text.trim();
    if (code.length < 6) {
      setState(() => _error = AppStrings.sharedCodeEmpty);
      return;
    }
    if (label.isEmpty) {
      setState(() => _error = AppStrings.sharedNameEmpty);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await SharedSync.joinGoal(code: code, label: label);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is SharedSyncException ? e.message : AppStrings.sharedSyncFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: SanityColors.surfaceCard,
      title: Text(
        AppStrings.sharedJoinTitle,
        style: const TextStyle(
            color: SanityColors.ink, fontSize: 18, fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppStrings.sharedJoinHint,
                style: const TextStyle(color: SanityColors.body, fontSize: 12)),
            const SizedBox(height: 12),
            TextField(
              controller: _code,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              maxLength: 8,
              style: const TextStyle(
                  color: SanityColors.ink,
                  letterSpacing: 2,
                  fontWeight: FontWeight.bold,
                  fontFamily: SanityType.monoFamily),
              decoration: _fieldDecoration(AppStrings.sharedInviteCode)
                  .copyWith(counterText: ''),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: _name,
              style: const TextStyle(color: SanityColors.ink),
              decoration: _fieldDecoration(AppStrings.sharedYourName,
                  hint: AppStrings.sharedYourNameHint),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: const TextStyle(color: SanityColors.danger, fontSize: 12)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: Text(AppStrings.cancel,
              style: const TextStyle(color: SanityColors.body)),
        ),
        ElevatedButton(
          onPressed: _busy ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: SanityColors.primary,
            foregroundColor: SanityColors.onPrimary,
          ),
          child: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: SanityColors.onPrimary),
                )
              : Text(AppStrings.sharedJoinButton,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

class _AmountDialog extends StatefulWidget {
  final bool isDeposit;

  const _AmountDialog({required this.isDeposit});

  @override
  State<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends State<_AmountDialog> {
  final _amount = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _submit() {
    final value =
        double.tryParse(_amount.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (value <= 0) return;
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: SanityColors.surfaceCard,
      title: Text(
        widget.isDeposit ? AppStrings.sharedDeposit : AppStrings.sharedWithdraw,
        style: const TextStyle(
            color: SanityColors.ink, fontSize: 18, fontWeight: FontWeight.bold),
      ),
      content: TextField(
        controller: _amount,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(color: SanityColors.ink),
        decoration: _fieldDecoration('Rp'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(AppStrings.cancel,
              style: const TextStyle(color: SanityColors.body)),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: SanityColors.primary,
            foregroundColor: SanityColors.onPrimary,
          ),
          child: Text(AppStrings.save,
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- halaman

class SharedGoalPage extends StatefulWidget {
  final String goalId;

  const SharedGoalPage({super.key, required this.goalId});

  @override
  State<SharedGoalPage> createState() => _SharedGoalPageState();
}

class _SharedGoalPageState extends State<SharedGoalPage> {
  SharedGoalStat? _stat;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _load();
    // Tarik data terbaru diam-diam setelah layar tampil.
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync(quiet: true));
  }

  void _load() {
    final s = SharedLedger.stat(widget.goalId);
    if (!mounted) return;
    setState(() => _stat = s);
  }

  Future<void> _sync({bool quiet = false}) async {
    if (_syncing) return;
    if (mounted) setState(() => _syncing = true);
    try {
      if (quiet) {
        await SharedSync.syncNow();
      } else {
        await SharedSync.syncOrThrow();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppStrings.sharedSynced),
              backgroundColor: SanityColors.surfaceCard,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted && !quiet) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e is SharedSyncException
                ? e.message
                : AppStrings.sharedSyncFailed),
            backgroundColor: SanityColors.danger,
          ),
        );
      }
    }
    if (!mounted) return;
    setState(() => _syncing = false);
    _load();
  }

  Future<void> _addEntry(bool deposit) async {
    final amount = await showDialog<double>(
      context: context,
      builder: (_) => _AmountDialog(isDeposit: deposit),
    );
    if (amount == null || amount <= 0) return;

    await SharedLedger.addEntry(
      goalId: widget.goalId,
      kind: deposit ? 'deposit' : 'withdraw',
      amount: amount,
    );
    _load();

    // HP dulu, server belakangan: kirim di latar belakang.
    SharedSync.syncNow().then((ok) {
      if (ok && mounted) _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final stat = _stat;
    if (stat == null) {
      return Scaffold(
        backgroundColor: SanityColors.canvas,
        appBar: AppBar(backgroundColor: SanityColors.canvas),
        body: const Center(
            child: CircularProgressIndicator(color: SanityColors.primary)),
      );
    }

    final goal = stat.goal;

    return Scaffold(
      backgroundColor: SanityColors.canvas,
      appBar: AppBar(
        backgroundColor: SanityColors.canvas,
        elevation: 0,
        title: Text(
          AppStrings.sharedSavings,
          style: const TextStyle(
              color: SanityColors.ink, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _syncing ? null : () => _sync(),
            tooltip: AppStrings.sharedSyncNow,
            icon: _syncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: SanityColors.primary),
                  )
                : const Icon(Icons.sync_rounded, color: SanityColors.primary),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _headerCard(stat),
          const SizedBox(height: 16),
          if (stat.memberCount > 0) _membersCard(stat),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _addEntry(true),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(AppStrings.sharedDeposit),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SanityColors.primary,
                    foregroundColor: SanityColors.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _addEntry(false),
                  icon: const Icon(Icons.remove, size: 18),
                  label: Text(AppStrings.sharedWithdraw),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SanityColors.danger,
                    side: const BorderSide(color: SanityColors.danger),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (goal.inviteCode.isNotEmpty) _inviteCard(goal),
          const SizedBox(height: 20),
          Text(
            AppStrings.sharedHistory,
            style: const TextStyle(
                color: SanityColors.ink,
                fontSize: 16,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (stat.entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  AppStrings.sharedNoEntries,
                  style: const TextStyle(color: SanityColors.stone, fontSize: 13),
                ),
              ),
            )
          else
            ...stat.entries.map((e) => _entryRow(e)),
        ],
      ),
    );
  }

  Widget _headerCard(SharedGoalStat stat) {
    final goal = stat.goal;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: SanityColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            goal.name,
            style: const TextStyle(
              color: SanityColors.onPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.people_alt_rounded,
                  size: 14, color: SanityColors.onPrimary),
              const SizedBox(width: 6),
              Text(
                AppStrings.sharedMemberCount(stat.memberCount),
                style: TextStyle(
                  color: SanityColors.onPrimary.withValues(alpha: 0.7),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              'Rp ${formatRupiah(stat.total)}',
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: SanityColors.onPrimary,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            AppStrings.sharedOfTarget(formatRupiah(goal.target)),
            style: TextStyle(
              color: SanityColors.onPrimary.withValues(alpha: 0.7),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: LinearProgressIndicator(
              value: stat.progress,
              backgroundColor: SanityColors.onPrimary.withValues(alpha: 0.18),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(SanityColors.onPrimary),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '${(stat.progress * 100).toStringAsFixed(1)}%',
                style: const TextStyle(
                  color: SanityColors.onPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (!stat.isCompleted)
                Text(
                  AppStrings.sharedRemaining(formatRupiah(stat.remaining)),
                  style: const TextStyle(
                    color: SanityColors.onPrimary,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _membersCard(SharedGoalStat stat) {
    final me = SharedLedger.myUserId();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SanityColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.sharedWhoContributed,
            style: const TextStyle(
                color: SanityColors.ink,
                fontSize: 14,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ...stat.sortedShares.map((s) {
            final isMe = s.userId == me;
            final pct = stat.deposited > 0
                ? (s.deposited / stat.deposited * 100).clamp(0, 100)
                : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: isMe
                        ? SanityColors.primary
                        : SanityColors.secondary.withValues(alpha: 0.35),
                    child: Text(
                      (s.label.isEmpty ? '?' : s.label[0].toUpperCase()),
                      style: TextStyle(
                        color: isMe ? SanityColors.onPrimary : SanityColors.ink,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isMe ? AppStrings.sharedYou : s.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: SanityColors.ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppStrings.sharedContribution(
                              formatRupiah(s.deposited), pct.toStringAsFixed(0)),
                          style: const TextStyle(
                            color: SanityColors.body,
                            fontSize: 12,
                          ),
                        ),
                        if (s.withdrawn > 0)
                          Text(
                            AppStrings.sharedWithdrawal(formatRupiah(s.withdrawn)),
                            style: const TextStyle(
                              color: SanityColors.danger,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _inviteCard(SharedGoal goal) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SanityColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SanityColors.dividerDark),
      ),
      child: Row(
        children: [
          const Icon(Icons.vpn_key_rounded, color: SanityColors.stone, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.sharedInviteCode,
                  style: const TextStyle(
                      color: SanityColors.body, fontSize: 11),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  goal.inviteCode,
                  style: const TextStyle(
                    color: SanityColors.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: goal.inviteCode));
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(AppStrings.sharedCodeCopied),
                  backgroundColor: SanityColors.surfaceCard,
                ),
              );
            },
            icon: const Icon(Icons.copy_rounded,
                size: 14, color: SanityColors.primary),
            label: Text(AppStrings.sharedCopyCode,
                style:
                    const TextStyle(color: SanityColors.primary, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _entryRow(SharedEntry e) {
    final isMe = e.userId == SharedLedger.myUserId();
    final who = isMe ? AppStrings.sharedYou : e.label;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: SanityColors.surfaceCard,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(
              e.isDeposit
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              size: 16,
              color: e.isDeposit ? SanityColors.success : SanityColors.danger,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.sharedEntryWho(who,
                        e.isDeposit ? AppStrings.sharedDeposit : AppStrings.sharedWithdraw),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: SanityColors.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    _shortDate(e.at),
                    style: const TextStyle(
                        color: SanityColors.stone, fontSize: 11),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${e.isDeposit ? '+' : '−'}Rp ${formatRupiah(e.amount)}',
                  style: TextStyle(
                    color: e.isDeposit
                        ? SanityColors.success
                        : SanityColors.danger,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (e.dirty)
                  Text(
                    AppStrings.sharedPending,
                    style: const TextStyle(
                        color: SanityColors.stone, fontSize: 10),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
