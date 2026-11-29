import 'package:shared_preferences/shared_preferences.dart';

class LanguageService {
  static const String _languageKey = 'app_language';
  static String _currentLanguage = 'id'; // Default Indonesian

  static String get currentLanguage => _currentLanguage;
  static bool get isEnglish => _currentLanguage == 'en';
  static bool get isIndonesian => _currentLanguage == 'id';

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _currentLanguage = prefs.getString(_languageKey) ?? 'id';
  }

  static Future<void> setLanguage(String languageCode) async {
    _currentLanguage = languageCode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, languageCode);
  }

  static Future<void> toggleLanguage() async {
    final newLang = _currentLanguage == 'en' ? 'id' : 'en';
    await setLanguage(newLang);
  }
}
