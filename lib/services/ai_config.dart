/// Konfigurasi asisten AI (OpenAI-compatible: zrouter).
///
/// PENTING: key asli TIDAK disimpan di file ini dan tidak ikut ter-commit.
/// Simpan di `ai_key.json` (sudah di-.gitignore):
///
///   {"AI_KEY":"..."}
///
/// lalu jalankan/`flutter build` dengan `--dart-define-from-file=ai_key.json`.
/// `dev.py` sudah menambahkannya otomatis kalau file itu ada.
class AiConfig {
  static const String baseUrl = 'https://api.zrouter.dev/v1';
  static const String model = 'deepseek-v4.1-flash';

  /// Placeholder — isi key asli (lihat AGENTS.md bagian AI).
  static const String apiKey =
      String.fromEnvironment('AI_KEY', defaultValue: 'ISI_API_KEY_DI_SINI');

  static bool get isConfigured =>
      apiKey.isNotEmpty && !apiKey.startsWith('ISI_');
}
