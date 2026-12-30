import 'package:flutter/material.dart';

import 'services/ai_chat_controller.dart';
import 'services/ai_service.dart';
import 'services/ai_actions.dart';
import 'theme/sanity_theme.dart';
import 'widgets/ai_icon_picker.dart';

/// Chat dengan asisten AI.
///
/// State percakapan dipegang [AiChatController] (singleton), jadi request
/// tetap jalan walau user keluar dari halaman ini. Setiap perubahan data yang
/// diusulkan AI muncul sebagai kartu dengan tombol **Setuju** / **Tolak** —
/// tidak ada yang ditulis ke database tanpa ditekan user.
class AiChatPage extends StatefulWidget {
  final VoidCallback? onDataChanged;

  const AiChatPage({super.key, this.onDataChanged});

  @override
  State<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends State<AiChatPage> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  late final AiChatController _controller;
  int _lastCount = 0;
  bool _lastThinking = false;

  static const List<String> _suggestions = [
    'Tadi beli makan siang 15rb pakai cash',
    'Gaji mingguan masuk 150rb ke rekening',
    'Ringkas keuangan minggu ini dan kasih saran',
    'Buat kategori baru: Kopi',
  ];

  @override
  void initState() {
    super.initState();
    _controller = AiChatController.instance;
    _lastCount = _controller.messages.length;
    _lastThinking = _controller.thinking;
    _controller.setChatOpen(true);
    _controller.addListener(_onControllerChanged);
    _controller.ensureLoaded().then((_) {
      if (!mounted) return;
      _lastCount = _controller.messages.length;
      _lastThinking = _controller.thinking;
      setState(() {});
      _scrollToBottom();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.setChatOpen(false);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    final count = _controller.messages.length;
    final thinking = _controller.thinking;
    final changed = count != _lastCount || thinking != _lastThinking;
    _lastCount = count;
    _lastThinking = thinking;
    setState(() {});
    if (changed) _scrollToBottom();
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

  void _send([String? preset]) {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _controller.thinking || _controller.isBusyAction) {
      return;
    }
    if (preset == null) _input.clear();
    _controller.send(text);
    _scrollToBottom();
  }

  Future<void> _approve(AiMessage message) async {
    final ok = await _controller.approve(message);
    if (ok) widget.onDataChanged?.call();
  }

  Future<void> _reject(AiMessage message) async {
    await _controller.reject(message);
  }

  Future<void> _clearHistory() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SanityColors.surfaceCard,
        title: const Text(
          'Hapus riwayat chat?',
          style: TextStyle(color: SanityColors.ink, fontSize: 17),
        ),
        content: const Text(
          'Riwayat percakapan dengan AI dihapus. Data keuangan kamu tidak ikut berubah.',
          style: TextStyle(color: SanityColors.body, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Batal',
              style: TextStyle(color: SanityColors.body),
            ),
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
      await _controller.clearHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: SanityColors.canvas,
      appBar: AppBar(
        backgroundColor: SanityColors.canvas,
        foregroundColor: SanityColors.ink,
        elevation: 0,
        title: Row(
          children: [
            Icon(controller.icon, size: 18, color: SanityColors.primary),
            const SizedBox(width: 8),
            const Text(
              'Asisten AI',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ganti ikon AI',
            icon: const Icon(Icons.palette_outlined, size: 20),
            onPressed: () => showAiIconPicker(context),
          ),
          IconButton(
            tooltip: 'Hapus riwayat',
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed:
                controller.messages.isEmpty ||
                    controller.thinking ||
                    controller.isBusyAction
                ? null
                : _clearHistory,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: controller.messages.isEmpty
                ? _buildWelcome()
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
                    itemCount:
                        controller.messages.length +
                        (controller.thinking ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i >= controller.messages.length) {
                        return _buildTyping();
                      }
                      return _buildMessage(controller.messages[i]);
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
          child: Icon(_controller.icon, color: SanityColors.primary, size: 26),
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
          style: TextStyle(
            color: SanityColors.body,
            fontSize: 13,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Coba tulis:',
          style: TextStyle(
            color: SanityColors.stone,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: SanityColors.surfaceCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SanityColors.dividerDark),
                ),
                child: Text(
                  s,
                  style: const TextStyle(
                    color: SanityColors.body,
                    fontSize: 13,
                  ),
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
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: SanityColors.surfaceCard,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(4),
              bottomRight: Radius.circular(16),
            ),
            border: Border.all(color: SanityColors.dividerDark),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_controller.icon, size: 16, color: SanityColors.primary),
              const SizedBox(width: 8),
              const SizedBox(
                width: 13,
                height: 13,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: SanityColors.primary,
                ),
              ),
              const SizedBox(width: 9),
              const Text(
                'AI sedang berpikir...',
                style: TextStyle(color: SanityColors.body, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessage(AiMessage m) {
    final isUser = m.role == 'user';
    final maxBubble = MediaQuery.sizeOf(context).width * 0.78;
    if (isUser) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Align(
          alignment: Alignment.centerRight,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxBubble),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: SanityColors.primary,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(4),
                ),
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
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxBubble),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (m.text.trim().isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: SanityColors.surfaceCard,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                      bottomLeft: Radius.circular(4),
                      bottomRight: Radius.circular(16),
                    ),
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
                if (m.text.trim().isNotEmpty) const SizedBox(height: 8),
                _buildProposalCard(m),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProposalCard(AiMessage m) {
    final pending = m.status == 'pending';
    final busy = _controller.isBusyAction;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: SanityColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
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
              Expanded(
                child: Text(
                  pending
                      ? 'Menunggu persetujuanmu'
                      : (m.status == 'applied'
                            ? 'Sudah disetujui'
                            : (m.results.isNotEmpty
                                  ? 'Gagal dijalankan'
                                  : 'Ditolak')),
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
                    child: Icon(
                      Icons.circle,
                      size: 5,
                      color: SanityColors.stone,
                    ),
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
                    color: SanityColors.body,
                    fontSize: 11.5,
                    height: 1.3,
                  ),
                ),
              ),
          ],
          if (pending) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: busy ? null : () => _approve(m),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SanityColors.success,
                      foregroundColor: SanityColors.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Setuju',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: busy ? null : () => _reject(m),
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
    final blocked = _controller.thinking || _controller.isBusyAction;
    return Container(
      decoration: const BoxDecoration(
        color: SanityColors.canvas,
        border: Border(top: BorderSide(color: SanityColors.dividerDark)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
            decoration: BoxDecoration(
              color: SanityColors.surfaceCard,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: SanityColors.dividerDark),
            ),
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
                    style: const TextStyle(
                      color: SanityColors.ink,
                      fontSize: 13.5,
                    ),
                    decoration: const InputDecoration(
                      hintText:
                          'Cerita transaksi atau minta tolong apa saja...',
                      hintStyle: TextStyle(
                        color: SanityColors.stone,
                        fontSize: 13,
                      ),
                      filled: false,
                      isDense: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: blocked ? null : () => _send(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: blocked
                          ? SanityColors.stone
                          : SanityColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: blocked
                        ? const Padding(
                            padding: EdgeInsets.all(11),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: SanityColors.onPrimary,
                            ),
                          )
                        : const Icon(
                            Icons.arrow_upward_rounded,
                            color: SanityColors.onPrimary,
                            size: 20,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
