import 'package:flutter/material.dart';

import 'services/ai_actions.dart';
import 'services/ai_service.dart';
import 'theme/sanity_theme.dart';

/// Chat dengan asisten AI.
///
/// Setiap perubahan data yang diusulkan AI muncul sebagai kartu dengan tombol
/// **Setuju** / **Tolak** — tidak ada yang ditulis ke database tanpa ditekan
/// user.
class AiChatPage extends StatefulWidget {
  final VoidCallback? onDataChanged;

  const AiChatPage({super.key, this.onDataChanged});

  @override
  State<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends State<AiChatPage> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<AiMessage> _messages = [];
  bool _loading = false;
  bool _busyAction = false;

  static const List<String> _suggestions = [
    'Tadi beli makan siang 15rb pakai cash',
    'Gaji mingguan masuk 150rb ke rekening',
    'Ringkas keuangan minggu ini dan kasih saran',
    'Buat kategori baru: Kopi',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final stored = await AiService.loadHistory();
    if (!mounted) return;
    setState(() {
      _messages
        ..clear()
        ..addAll(stored);
    });
    _scrollToBottom();
  }

  Future<void> _persist() async {
    try {
      await AiService.saveHistory(_messages);
    } catch (_) {
      // Riwayat chat gagal disimpan tidak boleh membatalkan perubahan data.
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent + 240,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _loading || _busyAction) return;
    _input.clear();
    setState(() {
      _messages.add(AiMessage(role: 'user', text: text));
      _loading = true;
    });
    await _persist();
    _scrollToBottom();

    try {
      final reply = await AiService.send(_messages);
      if (!mounted) return;
      setState(() {
        _messages.add(AiMessage(
          role: 'assistant',
          text: reply.reply,
          actions: reply.actions,
          status: reply.actions.isEmpty ? 'none' : 'pending',
          raw: reply.raw,
        ));
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(AiMessage(
          role: 'assistant',
          text: e is AiException ? e.message : 'Terjadi kesalahan saat menghubungi AI.',
        ));
        _loading = false;
      });
    }
    await _persist();
    _scrollToBottom();
  }

  Future<void> _approve(AiMessage message) async {
    if (_busyAction || message.status != 'pending') return;
    setState(() => _busyAction = true);
    final results = <String>[];
    for (final action in message.actions) {
      try {
        results.add(await AiActions.apply(action));
      } catch (e) {
        results.add('Gagal: ${e.toString().replaceFirst('Exception: ', '')}');
      }
    }
    final anyOk = results.any((r) => !r.startsWith('Gagal'));
    message.status = anyOk ? 'applied' : 'rejected';
    message.results
      ..clear()
      ..addAll(results);
    if (!mounted) return;
    setState(() {
      _messages.add(AiMessage(
        role: 'assistant',
        text: anyOk
            ? '✅ Disetujui & dijalankan:\n${results.map((r) => '• $r').join('\n')}'
            : '❌ Gagal dijalankan:\n${results.map((r) => '• $r').join('\n')}',
      ));
      _busyAction = false;
    });
    widget.onDataChanged?.call();
    await _persist();
    _scrollToBottom();
  }

  Future<void> _reject(AiMessage message) async {
    if (_busyAction || message.status != 'pending') return;
    message.status = 'rejected';
    setState(() {
      _messages.add(AiMessage(
        role: 'assistant',
        text: '❌ Usulan ditolak. Tidak ada data yang diubah.',
      ));
    });
    await _persist();
    _scrollToBottom();
  }

  Future<void> _clearHistory() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SanityColors.surfaceCard,
        title: const Text('Hapus riwayat chat?',
            style: TextStyle(color: SanityColors.ink, fontSize: 17)),
        content: const Text(
          'Riwayat percakapan dengan AI dihapus. Data keuangan kamu tidak ikut berubah.',
          style: TextStyle(color: SanityColors.body, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: SanityColors.body)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: SanityColors.danger,
              foregroundColor: SanityColors.onError,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await AiService.clearHistory();
      if (!mounted) return;
      setState(() => _messages.clear());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SanityColors.canvas,
      appBar: AppBar(
        backgroundColor: SanityColors.canvas,
        foregroundColor: SanityColors.ink,
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.auto_awesome_rounded, size: 18, color: SanityColors.primary),
            SizedBox(width: 8),
            Text('Asisten AI', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Hapus riwayat',
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed: _messages.isEmpty ? null : _clearHistory,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _buildWelcome()
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                    itemCount: _messages.length + (_loading ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i >= _messages.length) return _buildTyping();
                      return _buildMessage(_messages[i]);
                    },
                  ),
          ),
          _buildComposer(),
        ],
      ),
    );
  }

  Widget _buildWelcome() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 30, 20, 20),
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: SanityColors.primary.withOpacity(0.14),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.auto_awesome_rounded,
              color: SanityColors.primary, size: 26),
        ),
        const SizedBox(height: 14),
        const Text(
          'Cerita aja, nanti aku catat.',
          style: TextStyle(
            color: SanityColors.ink,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Tulis apa yang baru kamu beli atau terima, atau minta aku '
          'membuat kategori, target tabungan, anggaran, dan lainnya. '
          'Setiap perubahan data minta persetujuanmu dulu (Setuju / Tolak).',
          style: TextStyle(color: SanityColors.body, fontSize: 13, height: 1.45),
        ),
        const SizedBox(height: 20),
        const Text(
          'Coba tulis:',
          style: TextStyle(color: SanityColors.stone, fontSize: 11.5, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        for (final s in _suggestions)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () => _send(s),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: SanityColors.surfaceCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SanityColors.dividerDark),
                ),
                child: Text(
                  s,
                  style: const TextStyle(color: SanityColors.body, fontSize: 13),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTyping() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: SanityColors.surfaceCard,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 13,
                  height: 13,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: SanityColors.primary),
                ),
                SizedBox(width: 9),
                Text('AI sedang berpikir...',
                    style: TextStyle(color: SanityColors.body, fontSize: 12.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessage(AiMessage m) {
    final isUser = m.role == 'user';
    if (isUser) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Align(
          alignment: Alignment.centerRight,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 300),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: SanityColors.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              m.text,
              style: const TextStyle(
                color: SanityColors.onPrimary,
                fontSize: 13.5,
                height: 1.35,
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (m.text.trim().isNotEmpty)
            Container(
              constraints: const BoxConstraints(maxWidth: 330),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: SanityColors.surfaceCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: SanityColors.dividerDark),
              ),
              child: Text(
                m.text,
                style: const TextStyle(
                  color: SanityColors.ink,
                  fontSize: 13.5,
                  height: 1.4,
                ),
              ),
            ),
          if (m.actions.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildProposalCard(m),
          ],
        ],
      ),
    );
  }

  Widget _buildProposalCard(AiMessage m) {
    final pending = m.status == 'pending';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: SanityColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: pending
              ? SanityColors.primary.withOpacity(0.45)
              : SanityColors.dividerDark,
          width: pending ? 1.2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                pending
                    ? Icons.fact_check_outlined
                    : (m.status == 'applied'
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded),
                size: 16,
                color: pending
                    ? SanityColors.primary
                    : (m.status == 'applied'
                        ? SanityColors.success
                        : SanityColors.stone),
              ),
              const SizedBox(width: 7),
              Text(
                pending
                    ? 'Menunggu persetujuanmu'
                    : (m.status == 'applied'
                        ? 'Sudah disetujui'
                        : (m.results.isNotEmpty ? 'Gagal dijalankan' : 'Ditolak')),
                style: TextStyle(
                  color: pending
                      ? SanityColors.primary
                      : (m.status == 'applied'
                          ? SanityColors.success
                          : SanityColors.stone),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final a in m.actions)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 5),
                    child: Icon(Icons.circle, size: 5, color: SanityColors.stone),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AiActions.describe(a),
                      style: const TextStyle(
                        color: SanityColors.ink,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (m.results.isNotEmpty) ...[
            const SizedBox(height: 2),
            for (final r in m.results)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '• $r',
                  style: const TextStyle(
                      color: SanityColors.body, fontSize: 11.5, height: 1.3),
                ),
              ),
          ],
          if (pending) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _busyAction ? null : () => _approve(m),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SanityColors.success,
                      foregroundColor: SanityColors.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Setuju',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busyAction ? null : () => _reject(m),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SanityColors.body,
                      side: const BorderSide(color: SanityColors.dividerDark),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Tolak', style: TextStyle(fontSize: 13)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildComposer() {
    return Container(
      decoration: const BoxDecoration(
        color: SanityColors.canvas,
        border: Border(top: BorderSide(color: SanityColors.dividerDark)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  style: const TextStyle(color: SanityColors.ink, fontSize: 13.5),
                  decoration: InputDecoration(
                    hintText: 'Cerita transaksi atau minta tolong apa saja...',
                    hintStyle: const TextStyle(color: SanityColors.stone, fontSize: 13),
                    filled: true,
                    fillColor: SanityColors.surfaceCard,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: SanityColors.dividerDark),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: SanityColors.dividerDark),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: SanityColors.primary),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _loading || _busyAction ? null : () => _send(),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _loading || _busyAction
                        ? SanityColors.stone
                        : SanityColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_upward_rounded,
                      color: SanityColors.onPrimary, size: 21),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
