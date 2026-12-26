/// Model ringkasan dampak penyelamatan pangan khusus akun Pembeli.
///
/// Server mengirim data ini di dua tempat:
/// - Di dalam `user.impact` pada endpoint #1, #2, #4, #5 (bernilai null jika role = seller).
/// - Di root JSON `"impact"` pada endpoint #12 GET /orders.
class BuyerImpactModel {
  /// Total berat bahan pangan yang berhasil diselamatkan pembeli (dalam kg).
  final double savedKg;

  /// Teks berat siap tampil dari server (contoh: `"500 gr"` jika < 1 kg, `"4,5 kg"` jika >= 1 kg).
  final String savedDisplay;

  /// Total penghematan uang pembeli dari harga diskon (dalam Rupiah).
  final int totalSavings;

  const BuyerImpactModel({
    required this.savedKg,
    required this.savedDisplay,
    required this.totalSavings,
  });

  /// Mengubah JSON `"impact"` dari server menjadi objek [BuyerImpactModel].
  factory BuyerImpactModel.fromJson(Map<String, dynamic> json) {
    return BuyerImpactModel(
      savedKg: (json['saved_kg'] as num?)?.toDouble() ?? 0.0,
      savedDisplay: (json['saved_display'] as String?) ?? '0 gr',
      totalSavings: (json['total_savings'] as num?)?.toInt() ?? 0,
    );
  }
}
