# JurnalFX

Jurnal trading otomatis untuk Android, dibangun dengan Flutter. JurnalFX menarik
data langsung dari akun [Myfxbook](https://www.myfxbook.com) kamu (login pakai
email & password **akun Myfxbook**, bukan password broker/investor MT4/MT5)
lewat API resmi & publik `https://www.myfxbook.com/api`, lalu menampilkannya
sebagai dashboard, kalender profit harian, riwayat trade, dan statistik
lanjutan — semuanya di-cache secara lokal supaya tetap bisa dibuka walau
sedang tidak ada internet.

> **Catatan keamanan:** password hanya digunakan sekali untuk login ke API
> Myfxbook. Session token & kredensial disimpan terenkripsi lewat
> `flutter_secure_storage` (Android Keystore), tidak pernah dalam bentuk
> plaintext di local storage biasa.

## Fitur

- **Dashboard** — Balance, Equity, Gain, Daily/Monthly %, Drawdown, Profit,
  Deposits, Withdrawals, plus grafik Equity Growth dengan overlay bar profit
  harian (`fl_chart`).
- **Kalender Profit** — kalender bulanan dengan gradasi hijau/merah sesuai
  besar profit/loss per hari, tap tanggal untuk detail profit, pips, dan
  jumlah trade.
- **History** — daftar semua trade tertutup, filter Hari Ini/Minggu
  Ini/Bulan Ini/Custom range, dan pencarian per pair.
- **Statistik Lanjutan** — Total Trades, Longs/Shorts Won %, Profitability
  bar, Profit Factor, Standard Deviation, Sharpe Ratio, Z-Score, Expectancy,
  Avg Win/Loss, Best/Worst Trade, Total Pips/Lots/Commission, AHPR/GHPR, Avg
  Trade Length, dan tabel Periods Comparison (Today/This Week/This
  Month/This Year).
- **Multi-akun** — dropdown di app bar untuk pindah antar akun Myfxbook jika
  kamu punya lebih dari satu.
- **Offline-first** — semua data terakhir tersimpan di Hive (lokal di HP),
  pull-to-refresh atau tombol refresh untuk sync ulang.
- **Kunci aplikasi** opsional dengan PIN/fingerprint perangkat (`local_auth`).
- Dark mode default, dengan toggle ke light mode.

## Cara pakai

1. Download APK terbaru dari tab **Releases** repo GitHub ini, install di HP
   Android (izinkan "install dari sumber tidak dikenal" jika diminta).
2. Buka app, login dengan **email & password akun Myfxbook** kamu (bukan
   password broker/MT4/MT5).
3. Pilih akun (jika lebih dari satu), lalu jelajahi Dashboard, Kalender,
   History, dan Statistik.
4. Tarik ke bawah (pull-to-refresh) atau tekan ikon refresh di app bar untuk
   sinkronisasi ulang ke Myfxbook.

Session Myfxbook berlaku sekitar 1 bulan; jika kadaluarsa, app akan otomatis
login ulang di background menggunakan kredensial yang tersimpan aman di
perangkat.

## Struktur project

```
lib/
  main.dart              # entry point, providers, auth-gated routing
  models/                 # Account, Trade, DailyData (+ lenient JSON parsing)
  services/                # myfxbook_api.dart, auth_service.dart, local_storage.dart
  providers/               # AccountDataProvider, SettingsProvider (state management)
  screens/                  # login, dashboard, calendar, history, stats, settings
  widgets/                   # stat card, equity chart, calendar cell, skeletons, dll
  theme/                      # warna, text style, ThemeData dark/light
  utils/                       # formatters, kalkulasi statistik trading
.github/workflows/build-apk.yml   # CI: build + release APK otomatis
```

`android/` **sengaja tidak disimpan di git.** Proyek native Android
(termasuk Gradle wrapper) dibuat otomatis setiap build oleh `flutter create`
di GitHub Actions, supaya selalu cocok dengan versi Flutter/Gradle/AGP yang
dipakai runner — tidak ada file wrapper biner yang perlu di-maintain manual.
Untuk development lokal, jalankan sekali:

```bash
flutter create --platforms=android --org com.jurnalfx .
```

## Build APK

### Otomatis lewat GitHub Actions (direkomendasikan, tanpa Android Studio)

Setiap push ke branch `main` otomatis men-trigger workflow
`.github/workflows/build-apk.yml`, yang akan:

1. Setup Flutter (stable channel) & JDK 17.
2. Generate project Android native (`flutter create --platforms=android`).
3. `flutter pub get` + `flutter build apk --release`.
4. Upload APK sebagai **artifact** workflow, dan sekaligus membuat
   **GitHub Release** baru berisi APK tersebut.

Bisa juga dipicu manual lewat tab **Actions → Build APK → Run workflow**.

Download APK: buka tab **Releases** repo ini di HP kamu, unduh file
`JurnalFX-vX.Y.Z-<build>.apk` dari release terbaru, lalu install.

### Build manual (kalau punya Flutter SDK & Android SDK terpasang)

```bash
flutter create --platforms=android --org com.jurnalfx .   # sekali saja
flutter pub get
flutter build apk --release
# hasil APK di build/app/outputs/flutter-apk/app-release.apk
```

## Troubleshooting / known issues

### "Tidak bisa terhubung ke Myfxbook" padahal HP online (sudah terjadi & sudah di-guard)

**Penyebab:** `flutter create --platforms=android .` (dijalankan otomatis di
CI, lihat bagian di atas) hanya menambahkan
`<uses-permission android:name="android.permission.INTERNET"/>` ke
`android/app/src/debug/AndroidManifest.xml` dan `.../profile/AndroidManifest.xml`
— **bukan** ke `android/app/src/main/AndroidManifest.xml`, yaitu manifest
yang benar-benar dipakai `flutter build apk --release`. Akibatnya APK
release tidak punya izin akses internet sama sekali: setiap request HTTP
gagal di level socket OS (`Permission denied`/EACCES), dan sebelum fix ini
error tersebut ke-generalisasi jadi pesan "periksa koneksi internet" yang
menyesatkan (koneksi device-nya baik-baik saja).

**Status:** sudah diperbaiki di `.github/workflows/build-apk.yml`, step
**"Add required Android permissions"** — menyisipkan permission INTERNET ke
`main/AndroidManifest.xml` tepat setelah `flutter create` jalan. Step
berikutnya, **"Verify INTERNET permission is present in release manifest"**,
membaca ulang file itu dan **menggagalkan build** (`exit 1`) kalau
permission-nya somehow tidak ketemu — jadi kalau regresi ini terjadi lagi
(mis. karena template `flutter create` berubah di versi Flutter berikutnya),
ketahuan di GitHub Actions sebelum APK sempat dirilis, bukan setelah user
install.

Kalau kamu build manual secara lokal (bukan lewat CI) dan mengalami gejala
yang sama, cek manual:

```bash
grep INTERNET android/app/src/main/AndroidManifest.xml
```

Kalau kosong, tambahkan baris berikut tepat di bawah tag `<manifest ...>`
pembuka:

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

### Pesan error sekarang lebih spesifik

`lib/services/myfxbook_api.dart` membedakan beberapa jenis kegagalan alih-alih
satu pesan generik:

| Situasi | Pesan ke user |
|---|---|
| Tidak ada sinyal/DNS gagal/koneksi ditolak | "Tidak ada koneksi internet. Periksa Wi-Fi/data seluler kamu lalu coba lagi." |
| APK tidak punya izin INTERNET (bug di atas) | "Aplikasi tidak memiliki izin akses internet... Install ulang APK terbaru." |
| Timeout ke server Myfxbook | "Server Myfxbook tidak merespons (timeout). Coba lagi." |
| Gagal SSL/TLS handshake | "Koneksi aman (SSL/TLS) ke Myfxbook gagal..." |
| API Myfxbook balas `error: true` (mis. salah password) | Pesan asli dari field `message` API Myfxbook |
| Response sukses tapi gagal di-parse | "Terjadi kesalahan saat memproses data dari Myfxbook. Laporkan ke developer jika berulang." |

Base URL API selalu `https://www.myfxbook.com/api/...` lewat `Uri.https(...)`
(tidak mungkin fallback ke HTTP), dan setiap request mengirim header
`User-Agent` kustom karena beberapa jaringan/perangkat menolak request tanpa
User-Agent yang menyerupai browser.

## Tentang data & mata uang

- Semua nilai finansial ditampilkan dalam **mata uang asli akun Myfxbook**
  kamu (USD, IDR, dsb — sesuai broker), diambil langsung dari field
  `currency` API. Pengaturan format angka di Settings (ID/US) hanya
  mengubah gaya pemisah ribuan/desimal, bukan nilai tukar/konversi mata uang.
- Beberapa metrik lanjutan (AHPR, GHPR) adalah **estimasi** berbasis P/L
  harian relatif terhadap balance akhir hari tersebut, karena Myfxbook API
  publik tidak mengekspos equity-at-risk per transaksi. Ditandai
  "Estimasi harian" di UI.

## Disclaimer

JurnalFX adalah klien pihak ketiga yang hanya memanggil API resmi & publik
Myfxbook (`www.myfxbook.com/api`). Bukan produk resmi Myfxbook, dan bukan
nasihat finansial.
