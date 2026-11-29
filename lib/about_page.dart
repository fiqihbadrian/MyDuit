import 'package:flutter/material.dart';
import 'theme/sanity_theme.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0B0B),
        elevation: 0,
        title: const Text('Tentang MyUang'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // App Logo
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: const Color(0xFF212121),
                borderRadius: BorderRadius.circular(999),
                boxShadow: const [
                  BoxShadow(
                    color: SanityColors.ringFocus,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Image.asset(
                  'assets/logo.png',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(Icons.account_balance_wallet, size: 60, color: Color(0xFFAFCBEE));
                  },
                ),
              ),
            ),
            const SizedBox(height: 24),
            
            const Text(
              'MyUang',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Color(0xFFAFCBEE),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Aplikasi Manajemen Keuangan Pribadi',
              style: TextStyle(
                fontSize: 16,
                color: const Color(0xFFB9B9B9),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF212121),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Versi 1.0.3',
                style: TextStyle(
                  color: Color(0xFFAFCBEE),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            
            const SizedBox(height: 40),
            
            _buildInfoCard(
              'Tentang Aplikasi',
              'MyUang adalah aplikasi manajemen keuangan pribadi yang dirancang untuk membantu Anda mengelola uang dengan lebih baik. '
              'Dengan antarmuka yang sederhana dan intuitif, Anda dapat mencatat setiap transaksi, memantau pengeluaran, '
              'dan membuat keputusan finansial yang lebih bijak.\n\n'
              'Semua data disimpan secara lokal di perangkat Anda, menjamin privasi dan keamanan data keuangan Anda.',
              Icons.info_outline,
            ),
            
            _buildInfoCard(
              'Fitur Utama',
              '• Pencatatan transaksi (Pemasukan, Pengeluaran, Transfer)\n'
              '• Multi-wallet untuk berbagai akun\n'
              '• Kategori yang dapat disesuaikan\n'
              '• Analitik dan grafik interaktif\n'
              '• Filter periode (Harian, Bulanan, Tahunan)\n'
              '• Kalkulator built-in\n'
              '• Export ke Excel\n'
              '• Backup & Restore (JSON)\n'
              '• 100% Offline, tidak perlu internet\n'
              '• Dark mode yang nyaman di mata',
              Icons.star_outline,
            ),
            
            _buildInfoCard(
              'Mengapa MyUang?',
              '✓ Gratis tanpa iklan\n'
              '✓ Tidak perlu registrasi atau login\n'
              '✓ Data tersimpan lokal (privasi terjaga)\n'
              '✓ Tidak ada koneksi ke server eksternal\n'
              '✓ Antarmuka sederhana dan mudah digunakan\n'
              '✓ Fitur lengkap untuk manajemen keuangan\n'
              '✓ Update berkala dan dukungan aktif',
              Icons.check_circle_outline,
            ),
            
            const SizedBox(height: 32),
            
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF212121),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFAFCBEE).withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  const Text(
                    'Dikembangkan oleh',
                    style: TextStyle(
                      fontSize: 14,
                      color: const Color(0xFFB9B9B9),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Fiqih Badrian',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFAFCBEE),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'fiqihbadrian.dev',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFFAFCBEE),
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Full-stack Developer | Mobile App Developer',
                    style: TextStyle(
                      fontSize: 12,
                      color: const Color(0xFFB9B9B9),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 32),
            
            Text(
              '© 2026 MyUang. All rights reserved.',
              style: TextStyle(
                fontSize: 12,
                color: const Color(0xFF797979),
              ),
            ),
            
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String title, String content, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF212121),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFFAFCBEE), size: 24),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFFFFFFF),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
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
