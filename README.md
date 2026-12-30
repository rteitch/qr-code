# QR Scanner Pro

<p align="center">
  <img src="qrscanner-logo.png" width="150" alt="QR Scanner Pro Logo"/>
</p>

Aplikasi mobile berbasis **Flutter** untuk memindai QR Code & Barcode secara real-time dengan fitur auto zoom, multi-lens switching, scan dari galeri, smart actions, dan riwayat lokal.

---

## ⬇️ Download APK (Release Terbaru)

Unduh langsung dari halaman [**GitHub Releases (v1.1.0)**](https://github.com/rteitch/qr-code/releases/latest) atau pilih versi sesuai perangkat Android kamu:

| File APK | Target Perangkat | Ukuran | Download |
| :--- | :--- | :---: | :---: |
| `app-arm64-v8a-release.apk` | **Android 64-bit (Disarankan — mayoritas HP modern)** | 25,47 MB | [Download](https://github.com/rteitch/qr-code/releases/download/v1.1.0/app-arm64-v8a-release.apk) |
| `app-armeabi-v7a-release.apk` | Android 32-bit (HP lama) | 21,40 MB | [Download](https://github.com/rteitch/qr-code/releases/download/v1.1.0/app-armeabi-v7a-release.apk) |
| `app-x86_64-release.apk` | x86_64 / Emulator Android | 27,81 MB | [Download](https://github.com/rteitch/qr-code/releases/download/v1.1.0/app-x86_64-release.apk) |

---

## 📸 Tampilan Aplikasi

| Scanner | Hasil Scan (Wi-Fi) | Hasil Scan (URL) |
| :---: | :---: | :---: |
| <img src="docs/screenshots/01_scanner.png" width="220" alt="Halaman Scanner"/> | <img src="docs/screenshots/02_result_wifi.png" width="220" alt="Hasil Scan Wi-Fi"/> | <img src="docs/screenshots/03_result_url.png" width="220" alt="Hasil Scan URL"/> |

| Riwayat Scan | Pengaturan |
| :---: | :---: |
| <img src="docs/screenshots/04_history.png" width="220" alt="Halaman Riwayat"/> | <img src="docs/screenshots/05_settings.png" width="220" alt="Halaman Pengaturan"/> |

---

## ✨ Fitur

| Fitur | Deskripsi |
|-------|-----------|
| 📷 **Real-time QR Scanning** | Deteksi QR Code & Barcode secara langsung dari kamera dengan tap-to-focus |
| 🖼️ **Scan dari Galeri** | Pindai QR Code dari gambar atau screenshot di galeri perangkat |
| 🔍 **Auto Zoom** | Zoom otomatis (`mobile_scanner` v7) saat QR terlalu kecil atau jauh |
| 🎚️ **Manual & Pinch Zoom** | Slider zoom 1x–10x + pinch-to-zoom |
| 📸 **Multi-Lens Switch** | Beralih antar lensa (1x / 0.5x wide / telephoto) pada perangkat multi-kamera |
| 🔦 **Flash Control** | Aktifkan/nonaktifkan flash dengan indikator status real-time |
| ⚡ **Smart Actions** | Aksi otomatis sesuai tipe QR: Buka URL, Wi-Fi parser & copy password, Telepon, Email, SMS, Maps, Kontak, Salin & Bagikan |
| 📜 **Scan History** | Riwayat lokal SQLite terindeks dengan pencarian, swipe-to-delete + Undo |
| ⚙️ **Settings Persisten** | Toggle Auto Zoom, Getar saat Scan, dan Simpan Riwayat tersimpan permanen |
| 🎨 **Dark Theme** | UI Material 3 dark theme tanpa flash putih saat startup |

---

## 📱 Platform

| Platform | Minimum Version |
|----------|----------------|
| Android | API 26+ (Android 8.0) |
| iOS | iOS 14+ |

---

## 🛠️ Teknologi

| Teknologi | Package | Versi |
|-----------|---------|-------|
| **Framework** | Flutter | 3.44+ |
| **Language** | Dart | 3.12+ |
| **State Management** | flutter_riverpod | 2.6.1 |
| **Scanner** | mobile_scanner | 7.5.x |
| **Database** | sqflite | 2.4.x |
| **Navigation** | go_router | 14.x |
| **URL Launcher** | url_launcher | 6.x |
| **Gallery Picker** | image_picker | 1.x |
| **Share** | share_plus | 10.x |
| **Preferences** | shared_preferences | 2.x |

---

## 📂 Struktur Proyek

```
lib/
├── main.dart                              # Entry point + SharedPreferences init
├── core/
│   ├── database/
│   │   └── database_helper.dart           # SQLite helper (CRUD + indexed query)
│   ├── services/
│   │   └── url_service.dart               # External URI / URL launcher service
│   └── utils/
│       ├── constants.dart                 # Konstanta, warna, string
│       └── qr_parser.dart                 # Smart QR parser (URL/Wi-Fi/Telp/Email/SMS/Maps/Kontak)
├── features/
│   ├── scanner/
│   │   ├── pages/
│   │   │   ├── scanner_page.dart          # Halaman scanner utama (+ galeri & multi-lens)
│   │   │   └── result_page.dart           # Halaman hasil scan + Smart Actions
│   │   └── widgets/
│   │       ├── scanner_overlay.dart       # Viewfinder overlay
│   │       └── zoom_slider.dart           # Widget slider zoom (0.0-1.0 normalized)
│   ├── history/
│   │   ├── pages/
│   │   │   └── history_page.dart          # Halaman riwayat + pencarian + Undo
│   │   └── providers/
│   │       └── history_provider.dart      # State riwayat (optimistic update)
│   └── settings/
│       ├── pages/
│       │   └── settings_page.dart         # Halaman pengaturan
│       └── providers/
│           └── settings_provider.dart     # State pengaturan persisten
├── models/
│   └── scan_history.dart                  # Model scan history
└── routes/
    └── app_router.dart                    # Konfigurasi routing
```

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK 3.35+ ([Install Flutter](https://docs.flutter.dev/get-started/install))
- Android Studio / Xcode
- Android SDK (API 26+)

### Installation

1. **Clone repository**
   ```bash
   git clone <repository-url>
   cd qr-code
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run aplikasi**
   ```bash
   # Android
   flutter run

   # iOS
   flutter run -d ios
   ```

### Build APK

```bash
flutter build apk --debug
# Output: build/app/outputs/flutter-apk/app-debug.apk
```

```bash
flutter build apk --release --split-per-abi
# Output: build/app/outputs/flutter-apk/app-arm64-v8a-release.apk (lebih kecil & optimal)
```

---

## 📖 Cara Penggunaan

### 1. Scan QR Code
- Buka aplikasi → halaman scanner otomatis aktif
- Arahkan kamera ke QR Code
- Hasil scan akan muncul di halaman Result

### 2. Zoom Kamera
- **Auto Zoom**: Aktif secara default, otomatis zoom saat QR terlalu kecil
- **Manual Zoom**: Gunakan slider di bawah kamera atau pinch-to-zoom
- **Pengaturan**: Matikan auto zoom di halaman Settings jika ingin kontrol manual penuh

### 3. Ganti Lensa
- Tekan ikon 🔄 (Switch Lens) di header scanner
- Berputar: Normal → Wide → Telephoto → Normal

### 4. Flash
- Tekan ikon ⚡ untuk menyalakan/mematikan flash

### 5. Lihat Riwayat
- Tekan ikon 📜 (History) di header scanner
- Tap item untuk melihat detail
- Swipe kiri untuk menghapus item
- Tekan ikon 🗑️ untuk menghapus semua riwayat

### 6. Hasil Scan
- **Copy**: Salin isi QR ke clipboard
- **Open URL**: Buka link di browser (muncul otomatis untuk QR tipe URL)
- **Scan Again**: Kembali ke scanner

---

## 🗄️ Database Schema

**Table: `scan_history`**

| Field | Type | Keterangan |
|-------|------|------------|
| id | INTEGER | Primary key (auto-increment) |
| content | TEXT | Isi QR Code |
| type | TEXT | Tipe QR (URL, WIFI, EMAIL, PHONE, SMS, CONTACT, LOCATION, TEXT) |
| scanned_at | DATETIME | Waktu scan |

---

## ⚙️ Konfigurasi

### Android

- **minSdkVersion**: 26 (Android 8.0)
- **Permissions**: CAMERA, INTERNET, FLASHLIGHT
- **Manifest**: `android/app/src/main/AndroidManifest.xml`

### iOS

- **Minimum**: iOS 14+
- **NSCameraUsageDescription** sudah dikonfigurasi di `ios/Runner/Info.plist`

---

## 📄 License

This project is for educational purposes.

---

## 🙏 Acknowledgments

- [mobile_scanner](https://pub.dev/packages/mobile_scanner) — QR/Barcode scanner
- [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) — State management
- [sqflite](https://pub.dev/packages/sqflite) — SQLite database
- [go_router](https://pub.dev/packages/go_router) — Declarative routing