/// Konfigurasi asisten AI (OpenAI-compatible: zrouter).
///
/// PENTING: `apiKey` di file ini sengaja TIDAK ikut ter-commit ke GitHub.
/// Versi di repo hanya placeholder; isi key asli di laptop/HP yang dipakai
/// lalu jalankan sekali:
///
///   git update-index --skip-worktree lib/services/ai_config.dart
///
/// supaya perubahan key lokal tidak ikut ter-stage saat `git add`.
class AiConfig {
  static const String baseUrl = 'https://api.zrouter.dev/v1';
  static const String model = 'deepseek-v4.1-flash';

  /// Placeholder — isi key asli (lihat AGENTS.md bagian AI).
  static const String apiKey = 'ISI_API_KEY_DI_SINI';

  static bool get isConfigured =>
      apiKey.isNotEmpty && !apiKey.startsWith('ISI_');
}
