/// Konfigurasi utama aplikasi PanganLestari (Single Source of Truth).
///
/// Semua pengaturan koneksi server dikumpulkan di file ini agar jika ingin
/// berpindah dari Android Emulator ke HP fisik atau server Production,
/// cukup ubah 1 baris pada [baseUrl] saja.
class AppConfig {
  // Constructor private supaya class ini tidak perlu dibuat objeknya (cukup panggil AppConfig.baseUrl).
  AppConfig._();

  /// Base URL saat menjalankan backend Laravel secara lokal lewat Android Emulator.
  /// Catatan: Android Emulator memakai 10.0.2.2 untuk mengakses localhost laptop.
  static const String baseUrlEmulator = 'http://10.0.2.2:8000/api/v1';

  /// Base URL saat aplikasi sudah terhubung ke server online (Production).
  static const String baseUrlProduction = 'https://panganlestari.id/api/v1';

  /// Base URL aktif yang dipakai seluruh request API di aplikasi.
  /// Ubah ke [baseUrlProduction] atau `'http://<IP-WiFi-Laptop>:8000/api/v1'` saat testing HP fisik.
  static const String baseUrl = baseUrlEmulator;

  /// Batas waktu tunggu maksimal setiap request HTTP sebelum dianggap timeout.
  static const Duration requestTimeout = Duration(seconds: 20);

  /// Batas ukuran maksimal file foto yang diunggah (2 MB sesuai spesifikasi API).
  static const int maxPhotoSizeBytes = 2 * 1024 * 1024;
}
