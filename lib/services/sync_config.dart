/// Kredensial Supabase untuk fitur Tabungan Bareng.
///
/// URL + anon key **aman** dipublikasikan: yang menjaga data adalah RLS di
/// server (lihat `supabase/schema.sql`), bukan kerahasiaan key ini.
///
/// Kalau dua-duanya kosong, fitur Tabungan Bareng mati dengan rapi dan
/// aplikasi tetap 100% offline seperti sebelumnya.
class SyncConfig {
  const SyncConfig._();

  static const String supabaseUrl = 'https://llyotqcomkhzotgfhxfq.supabase.co';
  static const String supabaseAnonKey = 'sb_publishable_iSgIZBrAUre5VOKcOWU26A_g6NOJH9C';

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
