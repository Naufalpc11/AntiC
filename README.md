<p align="center">
  <img src="assets/icon/antic_logo.png" width="96" alt="AntiC logo" />
</p>

<h1 align="center">AntiC</h1>

<p align="center">
  Aplikasi Android sederhana berbasis Flutter & SQLite (100% offline) untuk menandai hari yang telah lolos dan menjaga streak harian.
</p>

## Fitur

- **Dashboard** — Streak harian, status hari ini, tombol cepat tandai/batal, ringkasan 7 hari terakhir, rekor, capaian bulan ini, dan total.
- **Catat** — Kalender interaktif bergaya biru muda ala Google Calendar dengan progres bulanan. Tanggal hari ini maupun sebelumnya dapat diubah; tanggal mendatang dikunci otomatis.
- **Pengaturan** — Tema (`Sistem`, `Terang`, `Gelap`), hapus semua data, serta halaman khusus **Notifikasi** berisi:
  - Pengingat harian dengan pemilih waktu *scroll-wheel* 24 jam
  - Suara bawaan aplikasi atau file audio kustom dari HP (lengkap dengan pratinjau)
  - Notifikasi pop-up (*heads-up*) & tampil di layar kunci dengan *smart skip* bila hari ini sudah ditandai
  - Status langsung izin notifikasi & optimasi baterai perangkat

## Teknologi

- Flutter (Material 3) · MVVM + Repository Pattern (`ChangeNotifier` + `ListenableBuilder`)
- SQLite (`sqflite`) untuk tabel `daily_logs` (`date_key TEXT PRIMARY KEY` berformat `YYYY-MM-DD`)
- `shared_preferences` (`SharedPreferencesAsync`) untuk pengaturan lokal
- `flutter_local_notifications` + `timezone` + `flutter_timezone`
- Native Kotlin `MethodChannel` + `FileProvider` untuk audio kustom, pratinjau, dan status optimasi baterai

## Menjalankan Proyek

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```
