/// Jembatan ringan antara DatabaseService dan layanan cloud (Google Drive).
///
/// Dipisah supaya DatabaseService tidak perlu mengimpor GoogleDriveService
/// (menghindari import melingkar).
class CloudSyncHook {
  CloudSyncHook._();

  /// Dipasang oleh GoogleDriveService saat aplikasi mulai.
  static void Function()? onDirty;

  /// Dipanggil setiap data lokal berubah.
  static void markDirty() {
    try {
      onDirty?.call();
    } catch (_) {
      // Sinkronisasi cloud tidak boleh mengganggu penyimpanan lokal.
    }
  }
}
