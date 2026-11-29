import 'package:flutter/material.dart';

class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0B0B),
        elevation: 0,
        title: const Text('Syarat dan Ketentuan'),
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
              'Syarat dan Ketentuan MyUang',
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
              'Penerimaan Ketentuan',
              'Dengan mengunduh, menginstal, atau menggunakan aplikasi MyUang, Anda setuju untuk terikat dengan syarat dan ketentuan berikut. Jika Anda tidak setuju, harap jangan gunakan aplikasi ini.',
            ),
            
            _buildSection(
              'Deskripsi Layanan',
              'MyUang adalah aplikasi manajemen keuangan pribadi yang menyediakan fitur:\n\n'
              '• Pencatatan transaksi (pemasukan, pengeluaran, transfer)\n'
              '• Manajemen multi-wallet/dompet\n'
              '• Analitik dan laporan keuangan\n'
              '• Kategori transaksi yang dapat disesuaikan\n'
              '• Ekspor data ke Excel dan JSON\n'
              '• Penyimpanan data lokal (offline)',
            ),
            
            _buildSection(
              'Penggunaan Aplikasi',
              'Anda setuju untuk:\n\n'
              '• Menggunakan aplikasi hanya untuk tujuan pribadi dan legal\n'
              '• Tidak menggunakan aplikasi untuk aktivitas ilegal\n'
              '• Tidak mencoba hack, reverse engineer, atau memodifikasi aplikasi\n'
              '• Menjaga keamanan perangkat dan data Anda sendiri\n'
              '• Membuat backup data secara berkala',
            ),
            
            _buildSection(
              'Tanggung Jawab Pengguna',
              'Anda bertanggung jawab atas:\n\n'
              '• Keakuratan data yang Anda masukkan\n'
              '• Backup dan keamanan data Anda\n'
              '• Keputusan keuangan berdasarkan data di aplikasi\n'
              '• Kehilangan data akibat kerusakan perangkat atau uninstall\n'
              '• Perangkat dan koneksi internet (jika diperlukan)',
            ),
            
            _buildSection(
              'Pembatasan Tanggung Jawab',
              'MyUang dan pengembang (Fiqih Badrian) TIDAK bertanggung jawab atas:\n\n'
              '• Kehilangan data akibat kerusakan perangkat\n'
              '• Keputusan keuangan yang buruk\n'
              '• Kesalahan dalam perhitungan atau laporan\n'
              '• Kerugian finansial dalam bentuk apapun\n'
              '• Bug atau error dalam aplikasi\n'
              '• Ketidakcocokan dengan perangkat tertentu\n\n'
              'APLIKASI DISEDIAKAN "SEBAGAIMANA ADANYA" TANPA JAMINAN APAPUN.',
            ),
            
            _buildSection(
              'Tidak Ada Saran Keuangan',
              'MyUang adalah alat bantu pencatatan, BUKAN penasihat keuangan. Aplikasi ini tidak memberikan:\n\n'
              '• Saran investasi\n'
              '• Rekomendasi keuangan profesional\n'
              '• Analisis risiko\n'
              '• Prediksi pasar atau finansial\n\n'
              'Konsultasikan dengan penasihat keuangan profesional untuk keputusan finansial penting.',
            ),
            
            _buildSection(
              'Hak Kekayaan Intelektual',
              'Semua hak atas MyUang (design, code, logo, nama) adalah milik pengembang. Anda dilarang:\n\n'
              '• Menyalin atau mendistribusikan aplikasi tanpa izin\n'
              '• Membuat aplikasi serupa menggunakan aset MyUang\n'
              '• Mengklaim aplikasi sebagai karya Anda',
            ),
            
            _buildSection(
              'Pembaruan dan Perubahan',
              'Kami berhak untuk:\n\n'
              '• Mengubah fitur aplikasi kapan saja\n'
              '• Menghentikan dukungan untuk versi tertentu\n'
              '• Memperbarui syarat dan ketentuan ini\n\n'
              'Perubahan akan diinformasikan melalui update aplikasi.',
            ),
            
            _buildSection(
              'Penghentian',
              'Kami dapat menghentikan akses Anda ke aplikasi jika:\n\n'
              '• Anda melanggar syarat dan ketentuan\n'
              '• Anda menggunakan aplikasi untuk aktivitas ilegal\n'
              '• Anda mencoba merusak atau hack aplikasi',
            ),
            
            _buildSection(
              'Hukum yang Berlaku',
              'Syarat dan ketentuan ini diatur oleh hukum yang berlaku di Indonesia. Setiap perselisihan akan diselesaikan di pengadilan yang berwenang.',
            ),
            
            _buildSection(
              'Kontak',
              'Untuk pertanyaan tentang syarat dan ketentuan, hubungi:\n\n'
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
