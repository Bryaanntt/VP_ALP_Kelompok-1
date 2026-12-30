// Ringkasan dampak penyelamatan pangan milik Pembeli (berat diselamatkan & total hemat Rupiah).
class BuyerImpactModel {
  final double savedKg;
  final String savedDisplay; // Teks siap tampil dari server, misal '500 gr' atau '4,5 kg'
  final int totalSavings;

  const BuyerImpactModel({
    required this.savedKg,
    required this.savedDisplay,
    required this.totalSavings,
  });

  factory BuyerImpactModel.fromJson(Map<String, dynamic> json) {
    return BuyerImpactModel(
      savedKg: (json['saved_kg'] as num?)?.toDouble() ?? 0.0,
      savedDisplay: (json['saved_display'] as String?) ?? '0 gr',
      totalSavings: (json['total_savings'] as num?)?.toInt() ?? 0,
    );
  }
}
