# Setup server untuk "Tabungan Bareng" (Supabase)

Fitur ini **opsional**: kalau `lib/services/sync_config.dart` masih kosong,
aplikasi tetap jalan 100% offline seperti sebelumnya dan bagian Tabungan
Bareng disembunyikan.

## 1. Bikin project (sekali saja, ~2 menit)

1. Buka [supabase.com](https://supabase.com) → **Start your project** → login pakai Google/GitHub.
2. **New project**
   - Name: `myduit`
   - Database password: bebas (aplikasi tidak memakai ini — catat saja)
   - Region: **Southeast Asia (Singapore)** — paling dekat
   - Plan: Free
   - Klik **Create new project**, tunggu sampai selesai provisioning (~1 menit).

## 2. Wajib: login anonim + tautan akun (satu halaman)

Aplikasi memakai identitas anonim dulu (fitur langsung jalan), lalu akun itu
bisa **ditautkan ke Google** dari halaman Profil.

Buka **Authentication → Sign In / Providers**, lalu di bagian *User Signups*:

- **Allow anonymous sign-ins** → ON (identitas default)
- **Allow manual linking** → ON (supaya akun anonim bisa ditautkan ke Google)

Klik **Save**.

## 2b. Opsional: login Google (biar data ikut akun Google)

Butuh OAuth client dari Google Cloud Console (gratis, ±3 menit).

### Google Cloud Console

1. Buka <https://console.cloud.google.com/apis/credentials> → pilih/bikin project.
2. **OAuth consent screen** (menu *OAuth consent screen* / *Google Auth Platform*):
   - User type: **External**
   - App name: `MyDuit`, user support email + developer email: email Google kamu
   - Save. Kalau status masih *Testing*, tambahkan email Google kamu (dan email
     pasangan) sebagai **Test users**.
3. **Credentials → Create credentials → OAuth client ID**
   - Application type: **Web application**
   - Name: `MyDuit`
   - **Authorized redirect URIs** (tempel persis):
     `https://llyotqcomkhzotgfhxfq.supabase.co/auth/v1/callback`
   - Create → catat **Client ID** dan **Client secret**.

### Supabase Dashboard

4. <https://supabase.com/dashboard/project/llyotqcomkhzotgfhxfq/auth/providers>
   → **Google** → aktifkan → tempel Client ID + Client secret → **Save**.
5. <https://supabase.com/dashboard/project/llyotqcomkhzotgfhxfq/auth/url-configuration>
   → **Redirect URLs** → tambahkan `myduit://login-callback` → **Save**.

Kalau dua langkah ini belum dikerjakan, membuka login Google akan berakhir
dengan pesan Supabase: `Unsupported provider: provider is not enabled`.

## 3. Jalankan skema## 3. Jalankan skema

- Menu kiri → **SQL Editor** → **New query**
- Tempel seluruh isi [`schema.sql`](schema.sql)
- Klik **Run** (harusnya "Success"). Aman dijalankan berulang kali.

Yang dibuat: tabel `shared_goals`, `shared_members`, `shared_entries`,
fungsi `shared_is_member`, RPC `shared_create_goal`, `shared_join_goal`,
dan RLS yang membatasi tiap orang hanya ke target yang ia ikuti.

## 4. Ambil kredensial → taruh di app

- Menu kiri → **Project Settings** → **API** (di versi baru: **API Keys**)
- Copy dua nilai ini:
  - **Project URL** → `https://xxxxxxxxxxxx.supabase.co`
  - **Publishable key** (diawali `sb_publishable_...`) — kalau project lama, pakai **anon public** (JWT `eyJ...`)

Isikan ke `lib/services/sync_config.dart`:

```dart
static const String supabaseUrl = 'https://xxxxxxxxxxxx.supabase.co';
static const String supabaseAnonKey = 'sb_publishable_xxxxxxxxxxxx';
```

Kedua nilai ini **boleh publik** (repo ini terbuka): yang menjaga data adalah
RLS di server, bukan kerahasiaan key. Yang **tidak boleh** pernah masuk app:
*service_role key* / *secret key*.

## 4. Cara pakai

1. HP A: tab **Goals** → bagian **Tabungan Bareng** → **Bikin bareng**
   → isi nama target, target dana, nama kamu → dapat **kode undangan 8 karakter**.
2. HP B: **Gabung kode** → ketik kode itu + nama kamu.
3. Berdua: **Setor** / **Tarik** → tercatat siapa yang menyetor berapa.
   Total dan riwayat sama di kedua HP.
4. Opsional: tab **More (Profil)** → **Akun Google** → **Hubungkan** → muncul
   popup pilih akun Google → setelah kembali, status jadi **Terhubung** dengan
   email kamu dan data bareng langsung disinkronkan ke akun itu.
   - Kalau HP ini sudah punya data bareng di akun anonim, akun Google
     **ditautkan** (uid tetap) jadi datanya tidak hilang.
   - Kalau belum, app langsung masuk ke akun Google yang sudah ada (mis. akun
     yang sama dengan HP pasangan) lalu menarik datanya.

## Catatan free tier

Supabase Free **menjeda project setelah 7 hari tanpa aktivitas**. Kalau kalian
sempat lama tidak membuka app dan muncul error sinkron, buka dashboard →
Project → **Restore project** (klik sekali).

Kalau nanti mau lebih dari 2 orang, tidak ada perubahan kode: cukup bagikan
kode undangan yang sama.
