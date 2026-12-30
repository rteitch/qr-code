import 'package:flutter/material.dart';

class AppConstants {
  static const String appName = 'QR Scanner Pro';
  static const String appVersion = '1.1.0';

  // Electric Blue / Cyan high-contrast palette
  static const Color primaryColor = Color(0xFF00B0FF);
  static const Color primaryDark = Color(0xFF0081CB);
  static const Color accentCyan = Color(0xFF00E5FF);
  static const Color secondaryColor = Color(0xFF26C6DA);
  static const Color successColor = Color(0xFF43A047);
  static const Color warningColor = Color(0xFFFF9100);
  static const Color darkBg = Color(0xFF0F131A);
  static const Color cardDark = Color(0xFF1A212D);
  static const Color textLight = Colors.white;

  // Zoom
  static const double minZoom = 1.0;
  static const double maxZoom = 10.0;

  // Database
  static const String dbName = 'qr_scanner_pro.db';
  static const int dbVersion = 2;
  static const String tableName = 'scan_history';
}

class AppStrings {
  static const String scanner = 'QR Scanner';
  static const String history = 'Riwayat Scan';
  static const String settings = 'Pengaturan';
  static const String qrResult = 'Hasil Scan';
  static const String copy = 'Salin';
  static const String share = 'Bagikan';
  static const String copied = 'Disalin ke clipboard';
  static const String openUrl = 'Buka URL';
  static const String openMaps = 'Buka di Maps';
  static const String callNumber = 'Telepon';
  static const String sendEmail = 'Kirim Email';
  static const String sendSms = 'Kirim SMS';
  static const String copyPassword = 'Salin Password';
  static const String scanAgain = 'Scan Lagi';
  static const String scanFromGallery = 'Galeri';
  static const String noQrInImage = 'QR Code tidak ditemukan pada gambar ini';
  static const String cannotOpenAction = 'Tidak dapat membuka tautan atau aplikasi terkait';
  static const String noHistory = 'Belum ada riwayat scan';
  static const String deleteHistory = 'Hapus Riwayat';
  static const String deleteHistoryConfirm = 'Yakin ingin menghapus semua riwayat?';
  static const String deletedItem = 'Riwayat dihapus';
  static const String undo = 'Urungkan';
  static const String cancel = 'Batal';
  static const String hapus = 'Hapus';
  static const String autoZoom = 'Auto Zoom';
  static const String autoZoomDesc = 'Otomatis zoom saat QR terlalu kecil atau jauh';
  static const String hapticFeedback = 'Getar saat Scan';
  static const String hapticFeedbackDesc = 'Bergetar singkat saat QR berhasil terbaca';
  static const String saveHistory = 'Simpan Riwayat';
  static const String saveHistoryDesc = 'Otomatis simpan hasil scan secara lokal';
}
