# AGENTS.md — MyDuit

Dokumen ini adalah **memori proyek** untuk sesi agen berikutnya. Baca dulu sebelum
mengerjakan apa pun, supaya tidak mengulang riset toolchain dari nol.

Terakhir diperbarui: 2026-11-29

---

## 1. Apa ini

Aplikasi keuangan pribadi Flutter (multi-wallet, goals, analytics, export Excel,
backup Google Drive, PIN lock, notifikasi, multi-bahasa).

- Nama paket: `my_duit`
- `applicationId`: `dev.fiqihbadrian.myuang` (namespace: `com.example.my_duit`)
- Versi: `1.0.11+11`
- Dart SDK constraint: `^3.10.4`
- Repo: `https://github.com/fiqihbadrian/MyDuit` (branch `main`)
  (sebelumnya bernama `MyUang`, sudah di-rename di GitHub)

---

## 2. Toolchain — JANGAN diubah tanpa alasan kuat

Semua ini **sudah terpasang dan terbukti bisa build**. Ubah satu saja, build rusak lagi.

| Komponen | Versi | Lokasi |
|---|---|---|
| Flutter | **3.38.5** (Dart 3.10.4) | `D:\dev\flutter338\flutter` |
| JDK | **17** (Temurin) | `D:\dev\jdk17` |
| Android SDK | 36.0.0 / platform android-37 | `C:\Users\User\AppData\Local\Android\Sdk` |
| AVD | `Medium_Phone_API_37.0` (x86_64, PlayStore) | `C:\Users\User\.android\avd` |
| Gradle wrapper | **8.14-all** | `android/gradle/wrapper/gradle-wrapper.properties` |
| AGP | **8.11.1** | `android/settings.gradle.kts` |
| Kotlin (KGP) | **2.2.20** | `android/settings.gradle.kts` |
| Pub cache | ~458 MB | `D:\dev\cache\pub` |
| Gradle cache | ~1.6 GB | `D:\dev\cache\gradle` |

### Environment shell (Linux/git-bash)
```bash
source /d/dev/fenv.sh
```
Isinya: `PUB_CACHE`, `GRADLE_USER_HOME`, `ANDROID_HOME`, `JAVA_HOME`, `PATH`.

### ⚠️ JEBAKAN TERBESAR: jangan upgrade Flutter
**Flutter 3.50.1 TIDAK BISA build proyek ini.** Alasannya:

- Flutter 3.50.1 butuh Gradle ≥ 9.3.1 + AGP ≥ 9.1.1.
- AGP 9 mewajibkan **built-in Kotlin** dan **membuang** plugin `kotlin-android`.
- Tapi plugin pihak ketiga yang dipakai proyek ini **masih pakai `kotlin-android`**:
  - `image_picker_android-0.8.13+17/android/build.gradle.kts`
  - `shared_preferences_android-2.4.23/android/build.gradle.kts`
  - `share_plus-7.2.2/android/build.gradle`
  - (`file_picker`, `google_sign_in_android`, `flutter_plugin_android_lifecycle` juga)
- File-file itu ada di **pub cache** (`D:\dev\cache\pub\hosted\pub.dev\`), bukan di repo.
  Mem-patch mereka = kerja sia-sia, akan hilang setiap `pub get`.

**Solusi yang dipakai: pakai Flutter 3.38.5** — Dart-nya 3.10.4, persis sesuai
`pubspec.yaml` (`sdk: ^3.10.4`). Tidak perlu menyentuh Gradle/AGP sama sekali.

Kalau suatu hari **harus** upgrade Flutter: pastikan semua dependency di
`pubspec.yaml` sudah rilis versi yang mendukung AGP 9 built-in Kotlin, **atau**
turunkan paket-paket itu ke versi yang tidak memakai `kotlin-android`.

---

## 3. Cara menjalankan

### Emulator — butuh driver kernel (admin)
```bash
sc query aehd          # harus STATE: 4 RUNNING
emulator -accel-check  # harus "AEHD ... is installed and usable"
```
Kalau STOPPED / tidak ada → double-click **`start-emulator.bat`**, klik **YES** di UAC.
Driver `aehd` (Android Emulator Hypervisor Driver 2.2) sudah terpasang di
`C:\Users\User\AppData\Local\Android\Sdk\extras\google\Android_Emulator_Hypervisor_Driver`.
Service `aehd` butuh admin untuk start; file `.sys` sudah ada di
`C:\Windows\System32\drivers\aehd.sys` dan `START_TYPE: SYSTEM_START`
(jadi **reboot juga akan menyalakannya otomatis**).

> Catatan: mesin ini **tidak** punya Hyper-V/VBS aktif, jadi **AEHD wajib**.
> Mode TCG (`-accel off`) pernah dicoba → emulator tidak pernah boot / segfault. Jangan diulang.

### Dev loop (hot reload) — INI YANG DIPAKAI SEHARI-HARI
```bash
cd D:\Fiqih\MyDuit
python dev.py
```
`dev.py` menjalankan `flutter run`, lalu **otomatis hot reload setiap kali file `.dart` disimpan**.

### Script bantu
- `start-emulator.bat` — nyalakan driver + emulator (butuh UAC sekali)
- `run-app.bat` — nyalakan emulator (kalau perlu) + `flutter run`
- `dev.py` — dev loop dengan auto hot reload

---

## 4. Angka waktu (terukur di mesin ini)

| Aksi | Waktu |
|---|---|
| Hot reload (`r`) | **0,55–0,66 detik** |
| Hot restart (`R`) | **1,57 detik** |
| `flutter run` dingin (Gradle + install) | ~19 detik |
| `flutter build apk --debug` | 24–38 detik |
| `flutter build apk` pertama kali (download Gradle 8.14, 706 MB) | ~16 menit (sekali saja) |
| `flutter build apk --release --no-tree-shake-icons` | ~155 detik, APK 59–62 MB |

**Aturan:** saat development **jangan** pakai `flutter build apk`. Pakai `dev.py`.

---

## 4b. Cara rilis APK (konvensi yang dipakai repo ini)

```bash
# 1. naikkan versi di pubspec.yaml  (mis. 1.0.10+10 -> 1.0.11+11)
#    format: <versionName>+<versionCode>, versionCode WAJIB naik

# 2. build
flutter build apk --release --no-tree-shake-icons
#    --no-tree-shake-icons WAJIB: app ini memakai IconData() non-const
#    (icon dari database), tanpa flag itu build gagal:
#    "Avoid non-constant invocations of IconData"

# 3. rename ikut konvensi aset release
cp build/app/outputs/flutter-apk/app-release.apk MyUang-<versi>.apk
#    aset release: MyUang-1.0.10.apk  (bukan MyDuit_*, walau repo sudah MyDuit)

# 4. tag + release, judul release = nomor versi tanpa 'v'
git tag v<versi> && git push origin v<versi>
gh release create v<versi> MyUang-<versi>.apk -t "<versi>"
```

### ⚠️ Upload aset 60 MB gagal lewat `gh release create`

Di jaringan mesin ini `gh release create/upload` **selalu gagal** untuk APK
~60 MB: `HTTP 408: Upload body timed out due to inactivity`. `gh` memakai
chunked transfer dengan jeda, dan GitHub membunuh koneksi kalau tidak ada
data masuk. Aset yang terlanjur setengah jalan tertinggal di state `starter`
dan `/releases/download/...` jadi **404**.

Yang berhasil — curl HTTP/1.1 dengan `Expect:` dimatikan:

```bash
TOKEN=$(gh auth token)
REL=$(gh api repos/fiqihbadrian/MyDuit/releases --jq '.[]|select(.tag_name=="v<versi>")|.id')
curl -s --http1.1 -H "Expect:"   -X POST -H "Authorization: token $TOKEN"   -H "Content-Type: application/octet-stream"   --data-binary @MyUang-<versi>.apk   "https://uploads.github.com/repos/fiqihbadrian/MyDuit/releases/$REL/assets?name=MyUang-<versi>.apk"
# -> ~740 KB/s, 62 MB ≈ 83 detik, HTTP 201
```

Selesai upload, **verifikasi** `size` + `digest` cocok lalu `curl -sL` URL
`/releases/download/...` dan bandingkan `sha256sum`. Aset dengan state
`starter` = rusak, hapus lewat
`DELETE /repos/.../releases/assets/<id>` (bukan `/releases/<id>/assets/<id>`).

Riwayat release: `v1.0.0` … `v1.0.4`, `v1.0.9`, `v1.0.10`, `v1.0.11`, `v1.0.12`, `v1.0.13`, `v1.0.14`, `v1.0.15`.

> **PENTING — keystore release hilang.** `android/key.properties` + file `.jks`
> tidak ada di mesin ini dan tidak pernah ter-commit (gitignored). Akibatnya
> APK rilis sekarang ditandatangani **debug key** (`CN=Android Debug`),
> sedangkan rilis lama `v1.0.9` memakai `CN=MyUang` (SHA-256
> `736fb02b…5f50`). Android **menolak update** kalau tanda tangannya beda:
> pengguna versi lama harus uninstall dulu (data Hive hilang kecuali sudah
> export JSON). Kalau keystore asli ditemukan, taruh di `android/` sebagai
> `key.properties` + `.jks` dan build ulang → tanda tangan kembali konsisten.

---

## 5. Arsitektur kode

### Data layer — Hive (NoSQL lokal), tanpa SQL/`sqflite`
`lib/services/database_service.dart` (710 baris, semua `static`) adalah **satu-satunya
gerbang data**. Jangan akses `Hive.box(...)` langsung dari UI.

```
wallets        → id, name, icon, color, balance, order, linkedApps
categories     → id, name, icon, color, type ('income'|'expense')
transactions   → id, type ('income'|'expense'|'transfer'|'goal_deposit'|'goal_withdraw'),
                 walletId, destinationWalletId, categoryId, goalId, amount,
                 description, attachmentPath, dateTime, isRecurring,
                 recurringPeriod, createdAt
goals          → targetAmount, currentAmount, deadline, description
profile        → data profil user + 'weeklyPlan' (rencana mingguan)
budgets        → categoryId, amount, period ('weekly')
pending_notifs → antrian notifikasi
```

**`profile['weeklyPlan']`** (ditambahkan) berisi:
`weeklyIncomeTarget`, `weeklySpendLimit`, `autoSaveEnabled`, `autoSaveAmount`,
`autoSaveGoalId`, `weekStartsOn`. Disimpan di profil supaya ikut export/import
JSON dan backup Google Drive tanpa perlu box baru.

### Siklus mingguan (fitur baru)
- `lib/services/weekly_cycle.dart` — batas minggu (Senin 00:00 → Minggu 23:59),
  `stat()`, `recent(n)`, `WeeklyStat.freeToSpend` / `daysLeft`.
- `lib/weekly_page.dart` — tab ke-2 "Minggu Ini": sisa bebas minggu ini,
  rincian per kategori vs anggaran, sisihan otomatis, grafik batang 8 minggu.
- `lib/services/simulation_seeder.dart` — isi data contoh 8 minggu
  (Rp 150.000 rekening + Rp 150.000 tunai/minggu, Rp 25.000 disisihkan).
- `DatabaseService._applyAutoSaveRule()` dipanggil dari `addTransaction`
  untuk `income`: menyisihkan `autoSaveAmount` ke `autoSaveGoalId`
  **sekali per minggu** (bukan sekali per transaksi — pemasukan user datang
  dua potongan di hari yang sama). Pakai `applyAutoSave: false` saat
  memanggil dari dalam aturan itu sendiri atau saat import.

> Catatan: nama bulan di `WeeklyCycle.label()` diambil dari `AppStrings`,
> **bukan** `DateFormat('id_ID')`. Locale intl tidak diinisialisasi di app ini
> dan memanggilnya melempar `LocaleDataException` saat build pertama.

Poin penting:
- `DatabaseService._updateWalletBalances()` / `_reverseWalletBalances()` otomatis
  menyesuaikan saldo wallet saat transaksi dibuat/diubah/dihapus. **Jangan ubah saldo manual.**
- Model Hive ada di `lib/models/`, digenerate `.g.dart` oleh `hive_generator`.
  Kalau ubah `@HiveField` → **wajib** jalankan:
  ```bash
  dart run build_runner build --delete-conflicting-outputs
  ```
- Menambah box baru aman (tidak merusak data lama). Menambah field ke
  `@HiveType` juga aman **selama** pakai `@HiveField` number baru, jangan yang lama.

### UI
- `lib/main.dart` (1220 baris) — shell navigasi utama
- 40 file `.dart` di `lib/` — satu file per halaman
- Tema terpusat: `lib/theme/sanity_theme.dart` (571 baris), font Poppins + IBMPlexMono
- Design token lengkap: **`DESIGN.md`** (706 baris) — baca ini sebelum bikin UI baru
- String multi-bahasa: `lib/services/app_strings.dart`
- Widget reusable: `lib/widgets/`

---

## 6. Perubahan yang sudah dilakukan (vs commit asli `b983176`)

Hanya **1 file** diubah + 3 file baru:

**`android/app/build.gradle.kts`** — `signingConfig` untuk `release` dan `debug`
sekarang fallback ke debug key kalau `key.properties` tidak ada:
```kotlin
signingConfig =
    if (keystorePropertiesFile.exists()) signingConfigs.getByName("release")
    else signingConfigs.getByName("debug")
```
Alasan: `key.properties` di-gitignore, jadi clone baru tidak punya keystore →
build gagal `SigningConfig "release" is missing required property "storeFile"`.
Release signing asli tetap utuh kalau `key.properties` ada.

**File baru:** `dev.py`, `start-emulator.bat`, `run-app.bat` (+ `AGENTS.md` ini),
`lib/services/weekly_cycle.dart`, `lib/services/simulation_seeder.dart`,
`lib/weekly_page.dart`.

**Fitur baru (siklus mingguan + auto-sisih):**
- Tab ke-2 "Minggu Ini" (nav bar 5 → 6 item, ikon `event_repeat`).
- Home: ringkasan "Minggu ini" menggantikan "Bulan ini", plus kartu
  "Aman dipakai minggu ini" dan penanda "disisihkan Rp x" / "belum nabung".
- Anggaran per kategori (mingguan) + bar yang berubah merah hanya kalau lewat.
- Auto-sisih: potong `autoSaveAmount` dari pemasukan pertama tiap minggu,
  sekali per minggu, langsung ke target. Bisa dimatikan lewat `weeklyPlan`.
- Tombol "Isi data simulasi" (ikon ✨ di app bar tab Minggu Ini) — **menghapus**
  transaksi/target/anggaran/wallet lalu mengisi 8 minggu contoh.

---

### Asisten AI (chat dengan persetujuan)
- `lib/services/ai_config.dart`: baseUrl `https://api.zrouter.dev/v1`, model
  `deepseek-v4.1-flash`. Key asli **tidak pernah** di source: taruh di
  `ai_key.json` (gitignored, `{"AI_KEY":"..."}`), dibaca lewat
  `--dart-define-from-file=ai_key.json` (dev.py otomatis; build rilis juga pakai
  flag itu).
- `lib/services/ai_service.dart`: kirim konteks user (dompet, kategori, target,
  anggaran, rencana mingguan, 40 transaksi terakhir) ke `/chat/completions`,
  parse JSON `{reply, actions:[{tool,args}]}`; toleran bentuk datar
  `{type: nama_tool, ...}`.
- `lib/services/ai_actions.dart`: `describe` (teks kartu) + `apply` (lewat
  `DatabaseService`). Tool: add/update/delete_transaction, add/update/delete_category,
  add/update/delete_wallet, add/update/delete_goal, set/delete_budget,
  set_weekly_plan, update_profile.
- `lib/ai_chat_page.dart`: chat + kartu usulan tombol **Setuju / Tolak**; tidak
  ada data diubah tanpa persetujuan. Riwayat di Hive box `ai_chat`.
- FAB `Asisten AI` di `lib/main.dart` (`_openAiChat`) kanan-bawah, di atas
  bottom nav (FAB y 1922-2069, nav y 2145-2303 di emulator 1080x2400).
- Tombol bintang "Isi data simulasi" + `lib/services/simulation_seeder.dart`
  sudah dihapus.
- Pie chart analytics: guard sections kosong agar sentuhan tidak
  `StateError: Bad state: No element` (fl_chart).
- Tabungan bareng: kode undangan sendiri ditolak (client pre-check + SQL
  `SUDAH_JADI_ANGGOTA`). Terapkan `supabase/schema.sql` di server bila belum.

## 7. Hal yang belum selesai / catatan

- `flutter pub get` mengeluarkan peringatan **symlink / Developer Mode** di Windows.
  Build tetap jalan; hanya peringatan. Kalau mau hilang: aktifkan Developer Mode
  (butuh admin).
- `.vscode/mcp.json` **ikut ter-commit** dan berisi API key pihak ketiga.
  Sebaiknya pindahkan keluar repo / tambahkan ke `.gitignore` (belum dilakukan).
- Visual Studio belum terpasang → target Windows desktop belum bisa dipakai.
  Target yang bisa: Android emulator, Chrome/Edge (web ada masalah renderer).
- Screenshot emulator: `adb shell screencap -p /sdcard/x.png` lalu `adb pull`.
  **Pakai `MSYS_NO_PATHCONV=1`** di git-bash, kalau tidak path `/sdcard/...` dirusak.

---

## 8. Preferensi user

- Bahasa: **Indonesia**.
- Instalasi baru: utamakan **disk D**, C hanya kalau tidak bisa.
- **Jangan** download ulang dari nol kalau file sudah ada.
- Tidak suka menunggu lama / eksplorasi bertele-tele. Kerjakan langsung, laporkan hasil.
- Ingin **lihat hasil cepat** → pakai hot reload (`dev.py`), bukan rebuild.

---

## 9. v1.0.12 — AI action fix + sinkron Google semua data

### Bug AI action
- Gejala: kartu "sudah disetujui" tapi data tidak berubah; error
  `type 'String' is not a subtype of type 'Map<String, Object>?' of 'other'`.
- Penyebab: balasan model kadang memberi `args`/`arguments` berupa **string JSON**
  atau bentuk bersarang (`function`, map berkunci nama tool), sementara parser
  lama memaksa `whereType<Map>()` / cast ketat.
- Fix:
  - `AiAction.tryParse` + `_parseArgsValue` menerima Map, string JSON, JSON
    terbungkus teks, `key=value`, bentuk OpenAI `function`, bentuk `{tool:{...}}`.
  - `AiAction.fromMap` menormalisasi key & nested map; argumen `type`/`name`
    hanya dianggap nama tool kalau memang cocok `knownTools`, sisanya jadi args.
  - `AiService._parseReply` menerima `actions` berupa Map/String/List.
  - `AiMessage.fromMap` / `loadHistory` melewati satu baris rusak tanpa
    membuang seluruh riwayat; `saveHistory` gagal tidak membatalkan aksi.
  - `_approve` di `ai_chat_page.dart`: kalau semua `Gagal...` → status
    `rejected` (tidak lagi pura-pura "Sudah disetujui"); hasil error
    ditampilkan di kartu.
- Test: `test/ai_action_test.dart` ditambah 4 kasus (args string JSON,
  objek function OpenAI, map berkunci tool, arg String).

### Sinkron Google (semua data)
- `lib/services/cloud_sync_hook.dart`: hook `CloudSyncHook.onDirty` dipanggil
  `DatabaseService` + `SharedLedger` di setiap mutasi.
- `lib/services/database_service.dart`:
  - `_asMap`/`_mapList` toleran Map atau string JSON, skip baris rusak.
  - `exportAllData()` v1.0.12: profil, wallets, categories, transactions,
    goals, budgets, sharedGoals/Members/Entries, pendingNotifs, aiMessages.
  - `importAllData()` (restore penuh) & `mergeAllData()` (gabung per id,
    `updatedAt` terbaru menang) + `isFreshLocal()`.
  - Key identitas `sharedUserId/sharedLabel/sharedEmail` dipertahankan saat
    import/restore.
  - Semua mutasi menambah `updatedAt`/`createdAt` dan memanggil `markDirty`.
- `lib/services/google_drive_service.dart`: rewrite total:
  - `initialize(prefetch: true)` di `main()` sebelum `runApp`.
  - upload JSON semua data + `prefs` non-rahasia (PIN/security tidak ikut).
  - `signIn()`: seed nama/email dari akun Google → `onSignedInSync()`:
    HP kosong (`isFreshLocal`) → restore; ada data lokal → merge lalu backup.
  - `syncOnStart()`: tanpa backup → backup; ada perubahan lokal → merge/backup;
    remote lebih baru & lokal bersih → restore penuh.
  - auto-backup debounce 2 detik saat `CloudSyncHook.markDirty`.
  - `getLastBackupTime()` baca modifiedTime file Drive.
- `google_drive_settings_page.dart`: teks Indonesia, tombol **Sinkronkan
  sekarang** (`onSignedInSync`), cadangkan, pulihkan, putuskan.
- `more_page.dart`: menghubungkan **Akun Google** (Supabase shared) sekarang
  otomatis lanjut `GoogleDriveService.signIn()` untuk sinkron semua data;
  subtitle menu Google Drive menjelaskan cakupannya.
- `app_strings.dart`: teks googleAccountHint/googleConnectBody menyebut
  sinkron semua data.
- Catatan: penghapusan item saat dua perangkat sama-sama punya perubahan
  tertunda masih bisa muncul lagi karena merge bersifat union; upload lokal
  (dirty) menimpa remote sehingga hapus dari satu perangkat tersebar saat
  perangkat lain bersih.

### Release v1.0.12
- APK: `MyUang-1.0.12.apk` (64.494.185 bytes), sha256 `0960ea44e3624dae4520a7b0ceb3ea32aa8c14865772147df06f0bd179871cb4`.
- Release id `503373183`, asset id `969136732`, tag `v1.0.12`, commit `0bad3d1`.

## 10. v1.0.13 — AI jalan di background, tab Minggu, ikon AI, bubble full width

### AI chat controller
- `lib/services/ai_chat_controller.dart`: singleton `AiChatController.instance`
  (`ChangeNotifier`) — state chat (`messages`, `isSending`, `isBusyAction`,
  `hasUnread`, `initialized`, `iconIndex`, `_chatOpen`) hidup di luar halaman.
- `init()` dipanggil di `main()` sebelum `runApp` (timeout 3 dtk). Request AI
  tetap jalan walau user keluar dari `AiChatPage`; `setChatOpen(true/false)` di
  init/dispose halaman. Saat jawaban selesai ketika chat tidak terbuka,
  `hasUnread = true`.
- `send`, `approve`, `reject`, `clearHistory`, `setIconIndex`, `_persist`
  dipindah ke controller. Halaman chat hanya listen + render.
- 8 ikon AI: `auto_awesome_rounded`, `smart_toy_rounded`,
  `psychology_alt_rounded`, `assistant_rounded`, `chat_bubble_rounded`,
  `bolt_rounded`, `stars_rounded`, `emoji_objects_rounded`; label
  Kilau/Robot/Otak/Asisten/Obrolan/Kilat/Bintang/Ide; prefs `ai_icon_index`.
- `lib/widgets/ai_icon_picker.dart`: bottom sheet picker dipakai di app bar
  chat dan menu More → "Ikon Asisten AI".

### Main / FAB
- `main.dart` listen ke controller: FAB extended "AI berpikir..." + spinner
  saat `thinking`, "AI sudah menjawab" saat `hasUnread`, selain itu FAB bulat
  ikon pilihan user (`controller.icon`).

### Tab Minggu
- `weekly_page.dart`: kartu "Asisten AI · Minggu Ini" berisi ringkasan lokal
  (sisa bebas, hari tersisa, kategori terbesar), status chip
  (AI sedang berpikir / AI sudah menjawab / perlu persetujuan / siap bantu),
  input tanya + tombol kirim, quick chip "Ringkas minggu ini" dan
  "Cara nabung minggu ini", tombol "Lihat jawaban"/"Buka chat".
  Kirim lewat controller; bisa pindah tab saat AI berpikir.

### Bubble chat
- Bubble user & AI `width: double.infinity` dalam padding 14 kiri-kanan;
  kartu proposal juga full width (sebelumnya bubble menyempit mengikuti isi).

### Google Drive menu dihapus
- Entry "Hubungkan ke Google Drive" + `lib/google_drive_settings_page.dart`
  dihapus. Semua sinkron lewat menu "Akun Google" di More:
  dialog Sinkronkan sekarang → `GoogleDriveService.signIn()`/`onSignedInSync()`
  + `SharedSync.syncOrThrow()`; putuskan → `GoogleDriveService.signOut()` +
  `SharedSync.disconnectGoogle()`; link akun → auto Drive sign-in.
- `googleConnectBody` menjelaskan sinkron otomatis semua data.

### Verifikasi
- `flutter analyze --no-pub lib`: 0 error, 0 warning (199 info).
- `flutter test`: 13 passed.
- Emulator: kirim dari tab Minggu → pindah Home → FAB "AI berpikir..." lalu
  "AI sudah menjawab"; kartu Minggu menampilkan "AI sudah menjawab" +
  "Lihat jawaban"; bubble chat bounds 37..1043 (full width); picker ikon
  tersimpan; More tidak lagi memuat menu Drive.

### Release v1.0.13
- APK: `MyUang-1.0.13.apk` (64.559.721 bytes), sha256 `41057b14f98a3b511f4884d7eb09a0c793a955f84a17c688247731bd74d81425`.
- Release id `503392392`, asset id `969232570`, tag `v1.0.13`, commit code `592bb6c`, docs `16b2251`.

## 11. v1.0.14 — bubble chat gaya WhatsApp

- `ai_chat_page.dart`: bubble user `Align(centerRight)`, bubble AI
  `Align(centerLeft)`; keduanya `ConstrainedBox(maxWidth: lebar layar * 0.78)`
  dan tanpa `width: double.infinity` sehingga membungkus isi seperti WA.
- Sudut bubble: user `bottomRight` 4, AI `bottomLeft` 4, sisi lain 16.
  Padding list 12 kiri/kanan. `_buildTyping` ikut kiri dan menyempit.
- Kartu proposal aksi tetap di kiri, maksimal 78% layar; teks + kartu dalam
  satu kolom.
- Catatan: `uiautomator` melaporkan bounds node teks selebar parent; verifikasi
  visual pakai screenshot (`adb exec-out screencap`): bubble user kanan
  x≈681–1047 (pendek) / 396–1047 (panjang), bubble AI kiri x≈36–870.
- `flutter analyze --no-pub lib`: 0 error, 0 warning. `flutter test`: 13 passed.

### Release v1.0.14
- APK: `MyUang-1.0.14.apk` (64.559.721 bytes), sha256 `16aedd42dcfec5f93e81cf5157913d6c179f0c0bd5298b3bf72935f8e7f92a93`.
- Release id `504366407`, asset id `973419902`, tag `v1.0.14`, commit code `11a26f3`, docs `a8b7db1`.

## 12. v1.0.15 — ikon kategori/dompet bisa diatur AI & user + text box menyatu

- **Katalog ikon lengkap**: `assets/material_icons.json` (2231 ikon Material
  dasar, `{nama: codePoint}`) dihasilkan dari `icons.dart` Flutter 3.38.5.
  `lib/services/icon_catalog.dart` (`IconCatalog`) memuatnya via `rootBundle`
  dan menyediakan `ensureLoaded()`, `lookup(raw)`, `search(query)`,
  `nameForCodePoint`, `codePointForName`, `resolve(...)`. Input bisa int
  codePoint, hex `0x...`, nama Material, `Icons.nama`, atau alias Indonesia
  (`kopi`→`local_cafe`, `makan`→`restaurant`, `dompet`→`account_balance_wallet`,
  `investasi`→`trending_up`, `roket`→`rocket`, dll).
- **AI bisa ganti/tambah ikon**: `ai_actions.dart` menerima argumen `icon`
  (atau `iconName`/`ikon`/`simbol`/`iconCodePoint`) di `add_category`,
  `update_category`, `add_wallet`, `update_wallet`; `update_*` cukup kirim
  `changes: {"icon":"..."}`. Nilai disimpan tetap sebagai int codePoint di
  Hive. Preview Setuju/Tolak menampilkan `ikon: <nama>`. `ai_service.dart`
  memberi aturan + menampilkan nama ikon kategori/dompet di konteks.
- **Picker ikon**: `lib/widgets/icon_picker.dart` sekarang punya kolom cari,
  daftar "Semua (2231)" dari katalog + tetap ada ikon populer; dipakai di
  kategori, dompet, dan goal. Tidak perlu ubah skema Hive.
- **Text box menyatu**: composer chat AI (`ai_chat_page.dart`) dan input kartu
  AI tab Minggu (`weekly_page.dart`) kini satu container pill dengan tombol
  kirim di dalamnya (field `InputBorder.none`, tidak ada kotak terpisah).
- **Versi terpusat**: `lib/services/app_version.dart` (`kAppVersion = '1.0.15'`,
  `kAppVersionLabel = 'v1.0.15'`) dipakai di More ("Versi 1.0.15"), About,
  dan metadata export/backup (termasuk `database_service.dart` &
  `google_drive_service.dart`). `pubspec.yaml` `1.0.15+15`.
- **Verifikasi**: `flutter analyze --no-pub lib` 0 error/0 warning (200 info);
  `flutter test` 18 passed (termasuk `test/icon_catalog_test.dart`: katalog,
  alias, search, resolve, dan AI add/update ikon kategori/dompet). Emulator
  rilis: More menampilkan `Versi 1.0.15`, picker `Semua (2231)` + cari
  `rocket` → 2 hasil (`rocket`, `rocket launch`), AI chat "Ganti ikon kategori
  Jajan jadi rocket" → kartu `Ubah kategori Jajan · ikon: rocket_launch` →
  Setuju → `Kategori Jajan diperbarui.`

### Release v1.0.15
- APK: `MyUang-1.0.15.apk` (64.608.895 bytes), sha256 `e51a25466f57ad23e6a218e602a272a16631705ade2337c95c38737e29d8252a`.
- Release id `504660097`, asset id `974744751`, tag `v1.0.15`, commit code `dcaf5bb`, docs `eb9d26f`.
