# Plarita — Aplikasi Mobile Lari (Flutter)

Project aplikasi mobile tracking lari **Plarita** dibangun menggunakan **Flutter 3.41.9 (Dart 3.11.5)**.

## Tech Stack
- **Framework**: Flutter (Material 3, Dark Athletic Theme `#0B0F17` + Neon Volt `#C8FF00`)
- **GPS & Lokasi**: `geolocator`
- **Penyimpanan Lokal**: `shared_preferences`

## Struktur Folder (`lib/`)
- `lib/main.dart` — Entry point `PlaritaApp` dan navigasi bottom bar 4 tab (`Beranda`, `Lari`, `Aktivitas`, `Profil`)
- `lib/core/theme/plarita_theme.dart` — Design tokens warna dan tema gelap
- `lib/models/run_session.dart` — Model data `RunSession` & `RoutePoint`
- `lib/state/run_store.dart` — State management & persistensi riwayat lari
- `lib/utils/run_formatters.dart` — Helper durasi, pace, kalori, dan jarak Haversine
- `lib/widgets/` — Komponen custom UI (`WeeklyGoalRing`, `StatCard`, `RunHistoryCard`)
- `lib/screens/` — 4 halaman utama (`home_screen.dart`, `run_tracker_screen.dart`, `history_screen.dart`, `profile_screen.dart`)

## Menjalankan Project
```bash
cd plarita
C:\Users\ADVAN\flutter\bin\flutter.bat run
```
Atau tambahkan `C:\Users\ADVAN\flutter\bin` ke Windows PATH agar bisa langsung menjalankan `flutter run`.
