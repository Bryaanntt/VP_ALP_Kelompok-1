import '../constants/app_constants.dart';

/// Kumpulan fungsi bantu (helper) murni Dart untuk memformat data tampilan
/// dan menormalisasi input pengguna sesuai aturan PanganLestari.
///
/// Tidak memakai package eksternal tambahan agar ringan dan mudah dipahami.
class AppFormatters {
  AppFormatters._();

  /// Memformat angka harga menjadi format Rupiah Indonesia.
  /// Contoh: `7500` -> `'Rp 7.500'`, `195000` -> `'Rp 195.000'`.
  static String formatRupiah(int amount) {
    final isNegative = amount < 0;
    final digits = amount.abs().toString();
    final buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      final positionFromRight = digits.length - i;
      buffer.write(digits[i]);
      if (positionFromRight > 1 && positionFromRight % 3 == 1) {
        buffer.write('.');
      }
    }

    return isNegative ? '-Rp ${buffer.toString()}' : 'Rp ${buffer.toString()}';
  }

  /// Menormalisasi nomor WhatsApp input pengguna ke format `628xxx`.
  /// Contoh:
  /// - `'0812-3456-7890'` -> `'6281234567890'`
  /// - `'+62 812 3456 7890'` -> `'6281234567890'`
  /// - `'6281234567890'` -> `'6281234567890'`
  static String normalizePhoneTo62(String rawPhone) {
    // Hapus semua karakter selain angka (spasi, tanda +, tanda -, dll.)
    final digitsOnly = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');

    if (digitsOnly.isEmpty) return '';
    if (digitsOnly.startsWith('0')) {
      return '62${digitsOnly.substring(1)}';
    }
    if (digitsOnly.startsWith('8')) {
      return '62$digitsOnly';
    }
    return digitsOnly;
  }

  /// Memformat berat dalam kilogram mengikuti aturan `saved_display` pada API:
  /// - Di bawah 1 kg tampil dalam gram (contoh: `0.5` -> `'500 gr'`).
  /// - 1 kg ke atas tampil dalam kg dengan koma (contoh: `4.5` -> `'4,5 kg'`, `18.0` -> `'18 kg'`).
  static String formatWeightKg(double weightKg) {
    if (weightKg < 1.0) {
      final grams = (weightKg * 1000).round();
      return '$grams gr';
    }

    // Jika bilangan bulat (misal 18.0), hilangkan angka di belakang koma.
    if (weightKg == weightKg.roundToDouble()) {
      return '${weightKg.round()} kg';
    }

    // Tampilkan maksimal 2 angka di belakang koma dan ganti titik menjadi koma.
    final formatted = weightKg
        .toStringAsFixed(2)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '')
        .replaceAll('.', ',');

    return '$formatted kg';
  }

  /// Menghitung teks sisa waktu pengambilan sebelum [expiresAt] habis.
  /// Parameter [now] bersifat opsional agar fungsi ini mudah diuji pada unit test.
  static String formatRemainingTime(DateTime expiresAt, {DateTime? now}) {
    final currentTime = now ?? DateTime.now();
    final remaining = expiresAt.difference(currentTime);

    if (remaining.isNegative || remaining.inSeconds <= 0) {
      return 'Kedaluwarsa';
    }

    final hours = remaining.inHours;
    final minutes = remaining.inMinutes.remainder(60);
    final seconds = remaining.inSeconds.remainder(60);

    if (hours > 0) {
      return '$hours jam $minutes mnt';
    }
    return '$minutes mnt $seconds dtk';
  }

  /// Mengecek apakah pesanan berada di rentang boleh perpanjang (+45 menit),
  /// yaitu belum kedaluwarsa dan sisa waktu <= 15 menit.
  static bool isWithinExtendWindow(DateTime expiresAt, {DateTime? now}) {
    final currentTime = now ?? DateTime.now();
    final remaining = expiresAt.difference(currentTime);

    return remaining.inSeconds > 0 &&
        remaining.inSeconds <= AppConstants.extendWindowMinutes * 60;
  }
}
