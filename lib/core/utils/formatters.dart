import '../constants/app_constants.dart';

// Fungsi bantu untuk format Rupiah, nomor WA, berat, dan hitung mundur waktu ambil.
class AppFormatters {
  AppFormatters._();

  // Ubah angka jadi format Rupiah, contoh: 7500 -> 'Rp 7.500'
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

  // Rapikan nomor WA jadi format 628xxx (misal '0812-3456' -> '628123456')
  static String normalizePhoneTo62(String rawPhone) {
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

  // Format berat: < 1 kg jadi gram ('500 gr'), >= 1 kg jadi kg ('4,5 kg' atau '18 kg')
  static String formatWeightKg(double weightKg) {
    if (weightKg < 1.0) {
      final grams = (weightKg * 1000).round();
      return '$grams gr';
    }

    if (weightKg == weightKg.roundToDouble()) {
      return '${weightKg.round()} kg';
    }

    final formatted = weightKg
        .toStringAsFixed(2)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '')
        .replaceAll('.', ',');

    return '$formatted kg';
  }

  // Hitung teks sisa waktu ambil sebelum pesanan kedaluwarsa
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

  // Cek apakah sisa waktu sudah <= 15 menit (syarat tombol perpanjang +45 menit aktif)
  static bool isWithinExtendWindow(DateTime expiresAt, {DateTime? now}) {
    final currentTime = now ?? DateTime.now();
    final remaining = expiresAt.difference(currentTime);

    return remaining.inSeconds > 0 &&
        remaining.inSeconds <= AppConstants.extendWindowMinutes * 60;
  }
}
