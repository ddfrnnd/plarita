# Setup Backend Supabase untuk Plarita

Semua schema database, Row Level Security (RLS), RPC (`get_leaderboard`, `redeem_reward`, `join_challenge`), trigger otomatis progress challenge, dan storage bucket sudah disiapkan di folder `supabase/`.

---

## 1. Buat Project di Supabase Dashboard
1. Buka [supabase.com](https://supabase.com) → **New Project** → beri nama `plarita` (pilih region terdekat, mis. `ap-southeast-1` Singapore).
2. Setelah siap, buka **Project Settings → API** dan salin:
   - **Project URL** (`https://xxxx.supabase.co`)
   - **anon / public key** (`eyJ...`)

## 2. Jalankan SQL Migration & Seed
Buka **SQL Editor** di Supabase Dashboard:
1. Jalankan seluruh isi file `supabase/migrations/20261208000001_initial_schema.sql`.
2. Jalankan seluruh isi file `supabase/seed.sql` untuk mengisi data awal **Challenges** & **Rewards**.

*(Alternatif via Supabase CLI: `supabase link --project-ref <ref>` lalu `supabase db push`.)*

## 3. Aktifkan Auth (Email & Password + Google Sign-In)
1. Buka **Authentication → URL Configuration**:
   - **Site URL**: `com.plarita.plarita://login-callback/`
   - **Redirect URLs**: tambahkan `com.plarita.plarita://login-callback/`
2. Buka **Authentication → Providers → Email**:
   - Pastikan **Enable Email provider** aktif.
   - Untuk development cepat, kamu bisa mematikan sementara **Confirm email** agar akun baru langsung login tanpa verifikasi email.
3. Buka **Authentication → Providers → Google**:
   - Buat OAuth credentials di [Google Cloud Console](https://console.cloud.google.com/apis/credentials):
     - **Web application** Client ID + Client Secret → masukkan ke Supabase **Google Provider**, dan salin **Web Client ID** ke `GOOGLE_WEB_CLIENT_ID`.
     - **Android** OAuth Client ID dengan package `com.plarita.plarita` + SHA-1 debug/release keystore (jalankan `cd android && ./gradlew signingReport` untuk melihat SHA-1).
     - *(Opsional iOS)* **iOS** OAuth Client ID dengan Bundle ID `com.plarita.plarita` → salin ke `GOOGLE_IOS_CLIENT_ID`.
   - Di Google Cloud Console untuk Web Client, tambahkan Authorized Redirect URI:
     `https://<PROJECT-REF>.supabase.co/auth/v1/callback`

## 4. Buat `.env.json` Lokal (Jangan di-commit!)
Salin `.env.example.json` menjadi `.env.json` lalu isi kredensialmu:

```json
{
  "SUPABASE_URL": "https://xxxx.supabase.co",
  "SUPABASE_ANON_KEY": "eyJ...",
  "GOOGLE_WEB_CLIENT_ID": "xxxx.apps.googleusercontent.com",
  "GOOGLE_IOS_CLIENT_ID": ""
}
```

> File `.env.json` sudah masuk ke `.gitignore` sehingga aman tidak ter-push ke GitHub.

## 5. Jalankan Aplikasi Flutter
```bash
flutter run --dart-define-from-file=.env.json
```

Jika dijalankan **tanpa** `--dart-define-from-file=.env.json`, Plarita tetap berjalan normal dalam **mode lokal (offline)** menggunakan `SharedPreferences` sehingga pengembangan UI tidak terganggu.
