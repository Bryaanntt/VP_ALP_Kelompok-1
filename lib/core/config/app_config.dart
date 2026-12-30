// Pengaturan alamat server dan batas waktu koneksi HTTP.
// Kalau mau pindah dari emulator ke HP fisik atau server online, cukup ubah baseUrl di sini.
class AppConfig {
  AppConfig._();

  // Alamat server lokal khusus Android Emulator (10.0.2.2 = localhost laptop)
  static const String baseUrlEmulator = 'http://10.0.2.2:8000/api/v1';

  // Alamat server online kalau sudah hosting
  static const String baseUrlProduction = 'https://panganlestari.id/api/v1';

  // URL aktif yang dipakai seluruh aplikasi
  static const String baseUrl = baseUrlEmulator;

  // Batas tunggu maksimal request HTTP biar loading tidak muter terus kalau server macet
  static const Duration requestTimeout = Duration(seconds: 20);
}
