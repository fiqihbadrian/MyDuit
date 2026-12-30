import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ai_actions.dart';
import 'ai_service.dart';

/// Satu-satunya pemilik state percakapan AI.
///
/// Hidup di luar halaman chat supaya request ke server tetap jalan walau user
/// keluar dari halaman chat. Halaman chat, tombol FAB di root, dan kartu AI di
/// tab Minggu Ini semua mendengarkan controller ini.
class AiChatController extends ChangeNotifier {
  AiChatController._();

  static final AiChatController instance = AiChatController._();

  static const String _iconPrefKey = 'ai_icon_index';

  static const List<IconData> aiIcons = [
    Icons.auto_awesome_rounded,
    Icons.smart_toy_rounded,
    Icons.psychology_alt_rounded,
    Icons.assistant_rounded,
    Icons.chat_bubble_rounded,
    Icons.bolt_rounded,
    Icons.stars_rounded,
    Icons.emoji_objects_rounded,
  ];

  static const List<String> aiIconLabels = [
    'Kilau',
    'Robot',
    'Otak',
    'Asisten',
    'Obrolan',
    'Kilat',
    'Bintang',
    'Ide',
  ];

  final List<AiMessage> messages = [];
  bool isSending = false;
  bool isBusyAction = false;
  bool hasUnread = false;
  bool initialized = false;
  int iconIndex = 0;
  bool _chatOpen = false;

  Future<void>? _initFuture;

  IconData get icon =>
      aiIcons[iconIndex.clamp(0, aiIcons.length - 1)];
  String get iconLabel =>
      aiIconLabels[iconIndex.clamp(0, aiIconLabels.length - 1)];

  Future<void> init() => _initFuture ??= _doInit();

  Future<void> ensureLoaded() async {
    if (!initialized) await init();
  }

  Future<void> _doInit() async {
    try {
      final stored = await AiService.loadHistory();
      if (messages.isEmpty && stored.isNotEmpty) {
        messages
          ..clear()
          ..addAll(stored);
      }
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(_iconPrefKey);
      if (saved != null && saved >= 0 && saved < aiIcons.length) {
        iconIndex = saved;
      }
    } catch (_) {}
    initialized = true;
    notifyListeners();
  }

  Future<void> setIconIndex(int index) async {
    final next = index.clamp(0, aiIcons.length - 1);
    if (next == iconIndex) return;
    iconIndex = next;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_iconPrefKey, iconIndex);
    } catch (_) {}
  }

  /// Dipanggil halaman chat saat dibuka/ditutup.
  void setChatOpen(bool open) {
    _chatOpen = open;
    if (open && hasUnread) {
      hasUnread = false;
      notifyListeners();
    }
  }

  /// Apakah AI masih memproses permintaan di background.
  bool get thinking => isSending;

  Future<void> _persist() async {
    try {
      await AiService.saveHistory(messages);
    } catch (_) {
      // Riwayat chat gagal disimpan tidak boleh membatalkan perubahan data.
    }
  }

  Future<void> send(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || isSending || isBusyAction) return;
    if (!initialized) await init();
    if (isSending || isBusyAction) return;

    messages.add(AiMessage(role: 'user', text: text));
    isSending = true;
    hasUnread = false;
    notifyListeners();
    await _persist();

    final history = List<AiMessage>.from(messages);
    try {
      final reply = await AiService.send(history);
      messages.add(AiMessage(
        role: 'assistant',
        text: reply.reply,
        actions: reply.actions,
        status: reply.actions.isEmpty ? 'none' : 'pending',
        raw: reply.raw,
      ));
    } catch (e) {
      messages.add(AiMessage(
        role: 'assistant',
        text: e is AiException
            ? e.message
            : 'Terjadi kesalahan saat menghubungi AI.',
      ));
    }
    isSending = false;
    if (!_chatOpen) hasUnread = true;
    notifyListeners();
    await _persist();
  }

  Future<bool> approve(AiMessage message) async {
    if (isBusyAction || message.status != 'pending') return false;
    isBusyAction = true;
    notifyListeners();
    final results = <String>[];
    try {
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
      messages.add(AiMessage(
        role: 'assistant',
        text: anyOk
            ? '✅ Disetujui & dijalankan:\n${results.map((r) => '• $r').join('\n')}'
            : '❌ Gagal dijalankan:\n${results.map((r) => '• $r').join('\n')}',
      ));
      isBusyAction = false;
      if (!_chatOpen) hasUnread = true;
      notifyListeners();
      await _persist();
      return anyOk;
    } catch (_) {
      isBusyAction = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> reject(AiMessage message) async {
    if (isBusyAction || message.status != 'pending') return;
    message.status = 'rejected';
    messages.add(AiMessage(
      role: 'assistant',
      text: '❌ Usulan ditolak. Tidak ada data yang diubah.',
    ));
    notifyListeners();
    await _persist();
  }

  Future<void> clearHistory() async {
    if (isSending || isBusyAction) return;
    messages.clear();
    hasUnread = false;
    notifyListeners();
    try {
      await AiService.clearHistory();
    } catch (_) {}
  }
}

