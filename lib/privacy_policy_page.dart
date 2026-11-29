import 'package:flutter/material.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0B0B),
        elevation: 0,
        title: const Text('Kebijakan Privasi'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kebijakan Privasi MyUang',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFFAFCBEE),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Terakhir diperbarui: 14 Juni 2026',
              style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 12),
            ),
            const SizedBox(height: 24),
            
            _buildSection(
              'Pendahuluan',
              'MyUang adalah aplikasi manajemen keuangan pribadi yang dirancang untuk membantu Anda mengelola uang dengan lebih baik. Kami sangat menghargai privasi Anda dan berkomitmen untuk melindungi data pribadi Anda.',
            ),
            
            _buildSection(
              'Data yang Kami Kumpulkan',
              'MyUang TIDAK mengumpulkan, mengirim, atau membagikan data pribadi Anda ke server eksternal. Semua data yang Anda masukkan disimpan secara lokal di perangkat Anda:\n\n'
              '• Informasi profil (nama, email, nomor telepon - opsional)\n'
              '• Data transaksi keuangan\n'
              '• Data wallet/dompet\n'
              '• Data kategori\n'
              '• Pengaturan aplikasi\n\n'
              'Semua data tersimpan dalam storage lokal perangkat Anda dan TIDAK dikirim ke cloud atau server manapun.',
            ),
            
            _buildSection(
              'Bagaimana Kami Menggunakan Data',
              'Data yang Anda masukkan hanya digunakan untuk:\n\n'
              '• Menampilkan informasi keuangan Anda\n'
              '• Membuat laporan dan analitik\n'
              '• Menyediakan fitur backup/restore (ekspor/impor lokal)\n'
              '• Meningkatkan pengalaman pengguna aplikasi\n\n'
              'Data TIDAK digunakan untuk iklan, analitik pihak ketiga, atau tujuan komersial lainnya.',
            ),
            
            _buildSection(
              'Keamanan Data',
              'Karena semua data disimpan secara lokal di perangkat Anda, keamanan data bergantung pada keamanan perangkat Anda sendiri. Kami menyarankan:\n\n'
              '• Gunakan lock screen/password di perangkat\n'
              '• Backup data secara berkala menggunakan fitur ekspor\n'
              '• Jangan share file backup ke orang yang tidak dipercaya\n'
              '• Update sistem operasi perangkat secara teratur',
            ),
            
            _buildSection(
              'Izin Aplikasi',
              'MyUang meminta izin berikut:\n\n'
              '• STORAGE: Untuk menyimpan data lokal dan file ekspor\n'
              '• INTERNET (jika ada): TIDAK digunakan untuk mengirim data pribadi\n\n'
              'Kami TIDAK meminta akses ke kontak, lokasi, kamera, atau data sensitif lainnya.',
            ),
            
            _buildSection(
              'Hak Anda',
              'Anda memiliki kendali penuh atas data Anda:\n\n'
              '• Hapus data kapan saja melalui menu pengaturan\n'
              '• Ekspor data untuk backup\n'
              '• Uninstall aplikasi akan menghapus semua data lokal\n'
              '• Tidak ada akun yang perlu dihapus (aplikasi offline)',
            ),
            
            _buildSection(
              'Perubahan Kebijakan',
              'Kami dapat memperbarui kebijakan privasi ini dari waktu ke waktu. Perubahan akan diinformasikan melalui update aplikasi dan tanggal "Terakhir diperbarui" akan diubah.',
            ),
            
            _buildSection(
              'Kontak',
              'Jika Anda memiliki pertanyaan tentang kebijakan privasi ini, silakan hubungi:\n\n'
              'Email: fiqih@fiqihbadrian.dev\n'
              'Website: fiqihbadrian.dev',
            ),
            
            const SizedBox(height: 32),
            Center(
              child: Text(
                '© 2026 MyUang by Fiqih Badrian',
                style: TextStyle(color: const Color(0xFF797979), fontSize: 12),
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFFFFFFF),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            content,
            style: TextStyle(
              fontSize: 14,
              color: const Color(0xFFB9B9B9),
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
