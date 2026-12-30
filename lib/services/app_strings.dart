import 'language_service.dart';

class AppStrings {
  // Common
  static String get save => _get('Save', 'Simpan');
  static String get cancel => _get('Cancel', 'Batal');
  static String get delete => _get('Delete', 'Hapus');
  static String get edit => _get('Edit', 'Ubah');
  static String get close => _get('Close', 'Tutup');
  static String get add => _get('Add', 'Tambah');
  static String get search => _get('Search', 'Cari');
  static String get ok => _get('OK', 'OK');
  static String get yes => _get('Yes', 'Ya');
  static String get no => _get('No', 'Tidak');
  
  // Bottom Navigation
  static String get home => _get('Home', 'Home');
  static String get analytics => _get('Analytics', 'Analytics');
  static String get wallet => _get('Wallet', 'Wallet');
  static String get goals => _get('Goals', 'Goals');
  static String get more => _get('More', 'More');
  
  // Home Page
  static String get totalBalance => _get('Total Balance', 'Total Balance');
  static String get income => _get('Income', 'Income');
  static String get expense => _get('Expense', 'Expense');
  static String get net => _get('Net', 'Net');
  static String get thisMonth => _get('This month', 'Bulan ini');
  static String get thisWeek => _get('This week', 'Minggu ini');
  static String get all => _get('All', 'Semua');
  static String get noTransactions => _get('No transactions yet', 'Belum ada transaksi');
  static String get tapPlusToAdd => _get('Tap + button to add', 'Tekan tombol + untuk menambah');
  static String get searchTransactions => _get('Search transactions...', 'Cari transaksi...');
  
  // Transaction Types
  static String get incomeLabel => _get('Income', 'Pemasukan');
  static String get expenseLabel => _get('Expense', 'Pengeluaran');
  static String get transfer => _get('Transfer', 'Transfer');
  
  // Transaction Page
  static String get addTransaction => _get('Add Transaction', 'Tambah Transaksi');
  static String get editTransaction => _get('Edit Transaction', 'Edit Transaksi');
  static String get transactionType => _get('Transaction Type', 'Tipe Transaksi');
  static String get amount => _get('Amount', 'Jumlah');
  static String get fromWallet => _get('From Wallet', 'Dari Dompet');
  static String get toWallet => _get('To Wallet', 'Ke Dompet');
  static String get category => _get('Category', 'Kategori');
  static String get description => _get('Description', 'Keterangan');
  static String get descriptionOptional => _get('Description (Optional)', 'Keterangan (Opsional)');
  static String get addNote => _get('Add note...', 'Tambahkan catatan...');
  static String get saveTransaction => _get('Save Transaction', 'Simpan Transaksi');
  static String get enterAmount => _get('Enter transaction amount', 'Masukkan jumlah transaksi');
  static String get invalidAmount => _get('Invalid amount', 'Jumlah tidak valid');
  static String get selectDestinationWallet => _get('Select destination wallet', 'Pilih dompet tujuan');
  static String get walletsCannotBeSame => _get('Source and destination wallets cannot be same', 'Dompet sumber dan tujuan tidak boleh sama');
  static String get insufficientBalance => _get('Insufficient wallet balance for transfer', 'Saldo wallet tidak cukup untuk transfer');
  static String get transactionSaved => _get('Transaction saved successfully', 'Transaksi berhasil diperbarui');
  
  // Wallet Page
  static String get myWallets => _get('My Wallets', 'Dompet Saya');
  static String get addWallet => _get('Add Wallet', 'Tambah Dompet');
  static String get editWallet => _get('Edit Wallet', 'Edit Dompet');
  static String get walletName => _get('Wallet Name', 'Nama Dompet');
  static String get initialBalance => _get('Initial Balance', 'Saldo Awal');
  static String get icon => _get('Icon', 'Icon');
  static String get color => _get('Color', 'Warna');
  static String get selectIcon => _get('Select Icon', 'Pilih Icon');
  static String get selectColor => _get('Select Color', 'Pilih Warna');
  static String get deleteWallet => _get('Delete Wallet?', 'Hapus Dompet?');
  static String get deleteWalletConfirm => _get('Are you sure you want to delete this wallet?', 'Apakah kamu yakin ingin menghapus dompet ini?');
  static String get walletDeleted => _get('Wallet deleted successfully', 'Dompet berhasil dihapus');
  static String get enterWalletName => _get('Enter wallet name', 'Masukkan nama dompet');
  static String get walletSaved => _get('Wallet saved successfully', 'Dompet berhasil disimpan');
  
  // Wallet Detail
  static String get noTransactionsYet => _get('No transactions yet', 'Belum ada transaksi');
  static String get transactionDetails => _get('Transaction Details', 'Detail Transaksi');
  static String get type => _get('Type', 'Jenis');
  static String get date => _get('Date', 'Tanggal');
  static String get time => _get('Time', 'Jam');
  static String get deleteTransaction => _get('Delete Transaction?', 'Hapus Transaksi?');
  static String get deleteTransactionLabel => _get('Delete Transaction', 'Hapus Transaksi');
  static String get deleteTransactionConfirm => _get('Deleted transactions cannot be recovered.', 'Transaksi yang dihapus tidak dapat dikembalikan.');
  static String get transactionDeleted => _get('Transaction deleted successfully', 'Transaksi berhasil dihapus');
  
  // Goals Page
  static String get targetSavings => _get('Target Savings', 'Target Tabungan');
  static String get totalProgress => _get('Total Progress', 'Total Progress');
  static String get from => _get('from', 'dari');
  static String get achieved => _get('achieved', 'tercapai');
  static String get noGoalsYet => _get('No savings targets yet', 'Belum ada target tabungan');
  static String get createTargetNow => _get('Create your savings target now!', 'Buat target tabunganmu sekarang!');
  static String get createTarget => _get('Create Target', 'Buat Target');
  static String get goalCompleted => _get('Completed!', 'Tercapai!');
  static String get target => _get('Target', 'Target');
  static String get remaining => _get('Remaining', 'Sisa');
  
  // Goal Detail
  static String get addFunds => _get('Add Funds', 'Tambah Dana');
  static String get withdrawFunds => _get('Withdraw', 'Tarik Dana');
  static String get goalDetails => _get('Goal Details', 'Detail Target');
  static String get collected => _get('Collected', 'Terkumpul');
  static String get deadline => _get('Deadline', 'Deadline');
  static String get timeRemaining => _get('Time Remaining', 'Sisa Waktu');
  static String get note => _get('Note', 'Catatan');
  static String get transactionHistory => _get('Transaction History', 'Riwayat Transaksi');
  static String get noHistoryYet => _get('No history yet', 'Belum ada riwayat');
  static String get deleteGoal => _get('Delete Goal?', 'Hapus Target?');
  static String get cannotDelete => _get('Cannot Delete', 'Tidak Bisa Hapus');
  static String get goalHasBalance => _get('This goal still has a balance of', 'Target ini masih memiliki saldo');
  static String get withdrawFirst => _get('Withdraw the balance first before deleting the goal.', 'Tarik saldo terlebih dahulu sebelum menghapus target.');
  static String get withdrawBalance => _get('Withdraw Balance', 'Tarik Saldo');
  static String get deleteGoalConfirm => _get('Are you sure you want to delete this goal?', 'Apakah kamu yakin ingin menghapus target ini?');
  static String get goalDeleted => _get('Goal deleted successfully', 'Target berhasil dihapus');
  static String get fundsAdded => _get('Funds added successfully', 'Dana berhasil ditambahkan');
  static String get fundsWithdrawn => _get('Funds withdrawn successfully', 'Dana berhasil ditarik');
  static String get selectWallet => _get('Select wallet', 'Pilih wallet');
  static String get insufficientGoalBalance => _get('Insufficient goal balance', 'Saldo goal tidak cukup');
  static String get daysLeft => _get('days left', 'hari lagi');
  static String get dayLeft => _get('day left', 'hari lagi');
  static String get today => _get('Today!', 'Hari ini!');
  static String get pastDeadline => _get('Past deadline', 'Melewati deadline');
  
  // Add Goal
  static String get addGoal => _get('Create New Goal', 'Buat Target Baru');
  static String get editGoal => _get('Edit Goal', 'Edit Target');
  static String get goalName => _get('Goal Name', 'Nama Target');
  static String get goalNameHint => _get('e.g. Vacation to Bali, New Phone', 'Misal: Liburan ke Bali, HP Baru');
  static String get targetAmount => _get('Target Amount', 'Target Jumlah');
  static String get deadlineOptional => _get('Deadline (Optional)', 'Deadline (Opsional)');
  static String get selectTargetDate => _get('Select target date', 'Pilih tanggal target');
  static String get noteOptional => _get('Note (Optional)', 'Catatan (Opsional)');
  static String get addNoteOrMotivation => _get('Add note or motivation...', 'Tambahkan catatan atau motivasi...');
  static String get saveChanges => _get('Save Changes', 'Simpan Perubahan');
  static String get enterGoalName => _get('Enter goal name', 'Masukkan nama target');
  static String get enterTargetAmount => _get('Enter target amount', 'Masukkan target jumlah');
  static String get invalidTargetAmount => _get('Invalid target amount', 'Target jumlah tidak valid');
  static String get goalUpdated => _get('Goal updated successfully', 'Target berhasil diperbarui');
  static String get goalCreated => _get('Goal created successfully', 'Target berhasil dibuat');
  
  // Categories
  static String get manageCategories => _get('Manage Categories', 'Kelola Kategori');
  static String get addCategory => _get('Add Category', 'Tambah Kategori');
  static String get editCategory => _get('Edit Category', 'Edit Kategori');
  static String get categoryName => _get('Category name', 'Nama kategori');
  static String get categoryType => _get('Type', 'Tipe');
  static String get deleteCategory => _get('Delete Category?', 'Hapus Kategori?');
  static String get deleteCategoryConfirm => _get('Are you sure you want to delete category', 'Apakah kamu yakin ingin menghapus kategori');
  
  // More Page
  static String get profile => _get('Profile', 'Profil');
  static String get editProfile => _get('Edit Profile', 'Edit Profil');
  static String get settings => _get('Settings', 'Pengaturan');
  static String get notifications => _get('Notifications', 'Notifikasi');
  static String get language => _get('Language', 'Bahasa');
  static String get currency => _get('Currency', 'Mata Uang');
  static String get theme => _get('Theme', 'Tema');
  static String get about => _get('About', 'Tentang');
  static String get exportImportData => _get('Export & Import Data', 'Export & Import Data');
  static String get exportExcel => _get('Export to Excel', 'Export ke Excel');
  static String get helpSupport => _get('Help & Support', 'Bantuan & Dukungan');
  static String get privacyPolicy => _get('Privacy Policy', 'Kebijakan Privasi');
  static String get termsConditions => _get('Terms & Conditions', 'Syarat & Ketentuan');
  static String get aboutApp => _get('About App', 'Tentang Aplikasi');
  static String get version => _get('Version', 'Versi');
  
  // Days of week
  static String get sunday => _get('Sunday', 'Minggu');
  static String get monday => _get('Monday', 'Senin');
  static String get tuesday => _get('Tuesday', 'Selasa');
  static String get wednesday => _get('Wednesday', 'Rabu');
  static String get thursday => _get('Thursday', 'Kamis');
  static String get friday => _get('Friday', 'Jumat');
  static String get saturday => _get('Saturday', 'Sabtu');
  
  // Months
  static String get jan => _get('Jan', 'Jan');
  static String get feb => _get('Feb', 'Feb');
  static String get mar => _get('Mar', 'Mar');
  static String get apr => _get('Apr', 'Apr');
  static String get may => _get('May', 'Mei');
  static String get jun => _get('Jun', 'Jun');
  static String get jul => _get('Jul', 'Jul');
  static String get aug => _get('Aug', 'Ags');
  static String get sep => _get('Sep', 'Sep');
  static String get oct => _get('Oct', 'Okt');
  static String get nov => _get('Nov', 'Nov');
  static String get dec => _get('Dec', 'Des');

  // Tabungan Bareng (shared savings)
  static String get sharedSavings => _get('Shared savings', 'Tabungan Bareng');
  static String get sharedCreate => _get('Create', 'Bikin bareng');
  static String get sharedJoin => _get('Join code', 'Gabung kode');
  static String get sharedCreateTitle => _get('Create shared goal', 'Bikin tabungan bareng');
  static String get sharedJoinTitle => _get('Join shared goal', 'Gabung tabungan bareng');
  static String get sharedJoinHint =>
      _get('Type the 8-character code your partner sent you.',
          'Masukkan kode 8 karakter yang dikirim pasanganmu.');
  static String get sharedGoalName => _get('Goal name', 'Nama target');
  static String get sharedGoalNameHint => _get('e.g. Wedding fund', 'mis. Dana Nikah');
  static String get sharedTarget => _get('Target amount (Rp)', 'Target dana (Rp)');
  static String get sharedYourName => _get('Your name', 'Nama kamu');
  static String get sharedYourNameHint => _get('Shown to your partner', 'Tampil ke pasangan');
  static String get sharedInviteCode => _get('Invite code', 'Kode undangan');
  static String get sharedCreateButton => _get('Create', 'Bikin');
  static String get sharedJoinButton => _get('Join', 'Gabung');
  static String get sharedJoinSelf => _get(
      'That is your own invite code - you are already in this goal.',
      'Itu kode kamu sendiri - kamu sudah ada di target ini.');
  static String get sharedCodeEmpty => _get('Code is too short.', 'Kode belum benar.');
  static String get sharedNameEmpty => _get('Name can not be empty.', 'Nama kamu belum diisi.');
  static String get sharedGoalNameEmpty =>
      _get('Goal name can not be empty.', 'Nama target belum diisi.');
  static String get sharedTargetEmpty =>
      _get('Target must be more than 0.', 'Target harus lebih dari 0.');
  static String get sharedSyncFailed =>
      _get('Could not sync. Try again.', 'Gagal sinkron. Coba lagi.');
  static String get sharedSynced => _get('Synced', 'Sudah sinkron');
  static String get sharedSyncNow => _get('Sync now', 'Sinkronkan');
  static String get sharedDeposit => _get('Deposit', 'Setor');
  static String get sharedWithdraw => _get('Withdraw', 'Tarik');
  static String get sharedHistory => _get('History', 'Riwayat');
  static String get sharedNoEntries =>
      _get('No activity yet. Add your first deposit.',
          'Belum ada kejadian. Setor pertama kali.');
  static String get sharedWhoContributed => _get('Who saved what', 'Siapa nyumbang berapa');
  static String get sharedYou => _get('You', 'Kamu');
  static String get sharedCopyCode => _get('Copy', 'Salin');
  static String get sharedCodeCopied => _get('Code copied', 'Kode disalin');
  static String get sharedPending => _get('not sent yet', 'belum terkirim');
  static String get sharedEmptyHint => _get('Watch a goal together, both sides see the same total.',
      'Pantau target berdua — dua HP lihat angka terima yang sama.');

  // Akun Google (opsional, di halaman Profil)
  static String get googleAccount => _get('Google account', 'Akun Google');
  static String get googleAccountHint => _get(
      'Optional — sync shared savings and all data with Google.',
      'Opsional — sinkron tabungan bareng & semua data dengan Google.');
  static String get googleConnected => _get('Connected', 'Terhubung');
  static String get googleConnectFailed =>
      _get('Could not connect Google. Try again.', 'Gagal menghubungkan Google. Coba lagi.');
  static String get googleConnectTitle => _get('Connect Google account', 'Hubungkan akun Google');
  static String get googleConnectBody =>
      _get('Signing in with Google syncs shared savings and all your data (profile, wallets, income, savings goals) with that account. Allow Google Drive when asked so every change syncs automatically.',
          'Masuk dengan Google membuat tabungan bareng dan semua data (profil, dompet, pemasukan, target tabungan) ikut akun itu. Izinkan Google Drive saat diminta supaya setiap perubahan tersinkron otomatis.');
  static String get googleConnectButton => _get('Connect', 'Hubungkan');
  static String get googleSyncNow => _get('Sync now', 'Sinkronkan sekarang');
  static String get googleDisconnect => _get('Disconnect', 'Putuskan');
  static String get googleSyncedOk => _get('Synced with your Google account', 'Sudah sinkron dengan akun Google');
  static String get googleDisconnected => _get('Google disconnected', 'Akun Google diputuskan');
  static String get googleNotConfigured => _get('Server is not set up yet.', 'Server belum diatur.');

  static String sharedMemberCount(int n) =>
      _get(n == 1 ? '1 person' : '$n people', '$n orang');
  static String sharedOfTarget(String amount) =>
      _get('of Rp $amount', 'dari Rp $amount');
  static String sharedRemaining(String amount) =>
      _get('Rp $amount to go', 'sisa Rp $amount');
  static String sharedContribution(String amount, String pct) =>
      _get('deposited Rp $amount · $pct%', 'setor Rp $amount · $pct%');
  static String sharedWithdrawal(String amount) =>
      _get('withdrew Rp $amount', 'tarik Rp $amount');
  static String sharedEntryWho(String who, String kind) =>
      _get('$who · $kind', '$who · $kind');

  // Helper method
  static String _get(String en, String id) {
    return LanguageService.isEnglish ? en : id;
  }
  
  // Language names
  static String get english => 'English';
  static String get indonesian => 'Indonesia';
  
  // Get day name
  static String getDayName(int weekday) {
    final days = [sunday, monday, tuesday, wednesday, thursday, friday, saturday];
    return days[weekday % 7];
  }
  
  // Get month name
  static String getMonthName(int month) {
    final months = [jan, feb, mar, apr, may, jun, jul, aug, sep, oct, nov, dec];
    return months[month - 1];
  }
}
