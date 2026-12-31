# AntiC

Aplikasi Android sederhana berbasis **Flutter** yang berjalan **100% offline** untuk menandai hari ini telah lolos dan menjaga *streak* harian.

## Fitur Utama

- **Dashboard** — Menampilkan *streak* berjalan, status hari ini (dengan tombol cepat tandai/batal), ringkasan 7 hari terakhir, rekor terbaik, capaian bulan ini, dan total hari lolos.
- **Catat** — Kalender interaktif untuk menandai atau membatalkan tanggal hari ini maupun tanggal-tanggal sebelumnya. Tanggal mendatang dikunci otomatis.
- **Pengaturan** — Tema (`Sistem` / `Terang` / `Gelap`), jadwal pengingat harian (waktu bebas), pilihan suara notifikasi (bawaan aplikasi atau pilih file audio dari HP), pratinjau suara, tombol tes notifikasi pop-up/layar kunci, serta pintasan pengaturan notifikasi & optimasi baterai Android.

## Arsitektur & Teknologi

- **Framework**: Flutter (Material 3)
- **Pola Arsitektur**: MVVM + Repository Pattern (`ChangeNotifier` + `ListenableBuilder`)
- **Database Lokal**: SQLite (`sqflite`) dengan tabel `daily_logs` (`date_key TEXT PRIMARY KEY` berformat `YYYY-MM-DD`)
- **Preferensi Lokal**: `shared_preferences` (`SharedPreferencesAsync`)
- **Notifikasi Lokal**: `flutter_local_notifications` + `timezone` + `flutter_timezone`
  - Channel dinamis per versi suara (kompatibel Android 8.0+)
  - Pop-up (*heads-up*) & tampil di layar kunci (`Importance.max`, `Priority.high`, `NotificationVisibility.public`)
  - *Smart skip*: melewati pengingat hari ini bila hari ini sudah ditandai lolos
  - Native Android `MethodChannel` + `FileProvider` untuk memilih, menyalin, dan memberikan izin baca audio kustom ke `com.android.systemui`

## Menjalankan Proyek

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```
