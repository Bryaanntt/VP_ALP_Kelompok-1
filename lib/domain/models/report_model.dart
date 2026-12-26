/// Model laporan kendala transaksi yang dikirim Pembeli dari Riwayat Pesanan.
///
/// Berasal dari response endpoint #18 (`POST /orders/{id}/report`).
/// Catatan null-safety sesuai API Spec hal. 44:
/// - [description] boleh null kecuali jika `reason == 'lainnya'` (wajib diisi).
/// - [photoUrl] boleh null jika pembeli tidak mengunggah foto bukti.
class ReportModel {
  final int id;
  final int storeId;
  final int orderId;

  /// Alasan laporan: `'bahan_busuk'`, `'foto_tidak_sesuai'`, `'harga_tidak_sesuai'`,
  /// `'lapak_tutup'`, atau `'lainnya'`.
  final String reason;

  /// Penjelasan tambahan kendala dari pembeli (boleh null).
  final String? description;

  /// URL foto bukti kendala dari server (boleh null).
  final String? photoUrl;

  /// Status peninjauan laporan oleh Admin (bawaan `'pending'`).
  final String status;

  final DateTime createdAt;

  const ReportModel({
    required this.id,
    required this.storeId,
    required this.orderId,
    required this.reason,
    this.description,
    this.photoUrl,
    required this.status,
    required this.createdAt,
  });

  factory ReportModel.fromJson(Map<String, dynamic> json) {
    return ReportModel(
      id: (json['id'] as num).toInt(),
      storeId: (json['store_id'] as num).toInt(),
      orderId: (json['order_id'] as num).toInt(),
      reason: (json['reason'] as String?) ?? '',
      description: json['description'] as String?,
      photoUrl: json['photo_url'] as String?,
      status: (json['status'] as String?) ?? 'pending',
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
