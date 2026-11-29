import 'package:flutter/material.dart';

class HelpSupportPage extends StatelessWidget {
  const HelpSupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0B0B),
        elevation: 0,
        title: const Text('Bantuan & Dukungan'),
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
              'Bantuan & Dukungan',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFFAFCBEE),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Pertanyaan yang Sering Diajukan (FAQ)',
              style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14),
            ),
            const SizedBox(height: 32),
            
            _buildFAQItem(
              'Bagaimana cara menambah transaksi?',
              'Anda dapat menambah transaksi dengan 2 cara:\n\n'
              '1. Tekan tombol "+ Tambah" di halaman Beranda\n'
              '2. Tekan salah satu kartu wallet di halaman Wallet\n\n'
              'Pilih jenis transaksi (Pemasukan/Pengeluaran/Transfer), masukkan jumlah, pilih kategori, '
              'dan klik Simpan.',
              Icons.add_circle_outline,
            ),
            
            _buildFAQItem(
              'Bagaimana cara menggunakan kalkulator?',
              'Saat menambah transaksi:\n\n'
              '1. Ketuk icon kalkulator di sebelah kanan input jumlah\n'
              '2. Gunakan kalkulator untuk menghitung jumlah\n'
              '3. Tekan "= OK" untuk mengisi jumlah otomatis\n\n'
              'Kalkulator mendukung operasi +, -, ×, dan ÷',
              Icons.calculate_outlined,
            ),
            
            _buildFAQItem(
              'Bagaimana cara membuat wallet baru?',
              'Di halaman Wallet:\n\n'
              '1. Tekan tombol "+" di pojok kanan atas\n'
              '2. Masukkan nama wallet\n'
              '3. Pilih icon dan warna\n'
              '4. Klik Simpan\n\n'
              'Saldo awal wallet adalah 0. Anda bisa mengedit saldo di menu Edit Wallet.',
              Icons.account_balance_wallet_outlined,
            ),
            
            _buildFAQItem(
              'Bagaimana cara mengedit atau menghapus transaksi?',
              'Di halaman Beranda atau Wallet Detail:\n\n'
              '1. Ketuk transaksi yang ingin diubah\n'
              '2. Popup detail akan muncul\n'
              '3. Tekan "Ubah" untuk edit atau "Hapus" untuk menghapus (di wallet detail)\n\n'
              'Di halaman Beranda, hanya ada tombol "Ubah" untuk keamanan.',
              Icons.edit_outlined,
            ),
            
            _buildFAQItem(
              'Bagaimana cara melihat analitik?',
              'Di halaman Analytics:\n\n'
              '1. Pilih periode: Harian, Bulanan, atau Tahunan\n'
              '2. Ketuk tanggal untuk membuka kalender dan pilih periode\n'
              '3. Ketuk kartu Pendapatan/Pengeluaran/Bersih untuk filter\n'
              '4. Ketuk kategori untuk melihat grafik trend\n'
              '5. Tekan "Export" untuk download Excel',
              Icons.analytics_outlined,
            ),
            
            _buildFAQItem(
              'Bagaimana cara backup data?',
              'Di halaman More:\n\n'
              '1. Pilih "Ekspor/Impor Data"\n'
              '2. Tekan "Ekspor Data"\n'
              '3. File JSON akan tersimpan/terbagikan\n'
              '4. Simpan file di tempat yang aman\n\n'
              'Backup secara berkala untuk menghindari kehilangan data!',
              Icons.backup_outlined,
            ),
            
            _buildFAQItem(
              'Bagaimana cara restore/import data?',
              'Di halaman Ekspor/Impor Data:\n\n'
              '1. Tekan "Impor Data"\n'
              '2. Pilih file backup JSON\n'
              '3. Konfirmasi (data lama akan terhapus)\n'
              '4. Data baru akan dimuat\n\n'
              'PERHATIAN: Import akan menghapus semua data yang ada!',
              Icons.restore_outlined,
            ),
            
            _buildFAQItem(
              'Kenapa saldo wallet bisa negatif?',
              'Ini adalah fitur, bukan bug!\n\n'
              'Wallet dapat memiliki saldo negatif untuk mencerminkan situasi real:\n'
              '• Hutang atau overdraft\n'
              '• Kartu kredit yang belum dibayar\n'
              '• Pinjaman\n\n'
              'Total saldo di Beranda menghitung semua wallet termasuk yang negatif.',
              Icons.warning_amber_outlined,
            ),
            
            _buildFAQItem(
              'Apakah data saya aman?',
              'Ya! Semua data disimpan LOKAL di perangkat Anda:\n\n'
              '✓ Tidak ada koneksi ke server\n'
              '✓ Tidak ada upload data\n'
              '✓ Tidak ada tracking atau analytics\n'
              '✓ 100% offline dan private\n\n'
              'Pastikan perangkat Anda aman dengan password/PIN.',
              Icons.security_outlined,
            ),
            
            _buildFAQItem(
              'Bagaimana cara menambah kategori baru?',
              'Di halaman More atau saat menambah transaksi:\n\n'
              '1. Pilih "Kelola Kategori"\n'
              '2. Tekan tombol "+"\n'
              '3. Masukkan nama kategori\n'
              '4. Pilih tipe (Pemasukan/Pengeluaran/Transfer)\n'
              '5. Pilih icon dan warna\n'
              '6. Klik Simpan',
              Icons.category_outlined,
            ),
            
            const SizedBox(height: 40),
            
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF212121),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFAFCBEE).withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  Icon(Icons.support_agent, size: 48, color: const Color(0xFFAFCBEE)),
                  const SizedBox(height: 16),
                  const Text(
                    'Masih butuh bantuan?',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Hubungi kami untuk dukungan lebih lanjut',
                    style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  _buildContactButton(
                    'Email',
                    'fiqih@fiqihbadrian.dev',
                    Icons.email_outlined,
                  ),
                  const SizedBox(height: 12),
                  _buildContactButton(
                    'Website',
                    'fiqihbadrian.dev',
                    Icons.language,
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildFAQItem(String question, String answer, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF212121),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Theme(
        data: ThemeData.dark(),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          leading: Icon(icon, color: const Color(0xFFAFCBEE)),
          title: Text(
            question,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          children: [
            Text(
              answer,
              style: TextStyle(
                fontSize: 14,
                color: const Color(0xFFB9B9B9),
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactButton(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0B0B0B),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFAFCBEE), size: 20),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: const Color(0xFFB9B9B9),
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFAFCBEE),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
