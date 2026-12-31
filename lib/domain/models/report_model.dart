import '../../core/constants/app_constants.dart';
import 'store_model.dart';

// Hitungan laporan kendala yang masuk ke panel Admin (#26).
class AdminReportSummary {
  final int totalReports;
  final int pendingCount;
  final int reviewedCount;
  final int resolvedCount;

  const AdminReportSummary({
    required this.totalReports,
    required this.pendingCount,
    required this.reviewedCount,
    required this.resolvedCount,
  });

  factory AdminReportSummary.fromJson(Map<String, dynamic> json) {
    return AdminReportSummary(
      totalReports: (json['total_reports'] as num?)?.toInt() ?? 0,
      pendingCount: (json['pending_count'] as num?)?.toInt() ?? 0,
      reviewedCount: (json['reviewed_count'] as num?)?.toInt() ?? 0,
      resolvedCount: (json['resolved_count'] as num?)?.toInt() ?? 0,
    );
  }
}

// Data laporan kendala transaksi dari Pembeli (#18) yang juga dibaca Admin (#26, #27).
class ReportModel {
  final int id;
  final int storeId;
  final int orderId;
  final String reason;
  final String? description; // Wajib diisi hanya kalau reason == 'lainnya'
  final String? photoUrl; // Foto bukti (opsional)
  final String status; // 'pending', 'reviewed', atau 'resolved'
  final DateTime createdAt;
  final String? orderCode; // Terisi di halaman Admin (#26 & #27)
  final String? buyerName; // Terisi di halaman Admin (#26 & #27)
  final StoreModel? store; // Info toko & rating untuk dibaca Admin (#26 & #27)

  const ReportModel({
    required this.id,
    required this.storeId,
    required this.orderId,
    required this.reason,
    this.description,
    this.photoUrl,
    required this.status,
    required this.createdAt,
    this.orderCode,
    this.buyerName,
    this.store,
  });

  factory ReportModel.fromJson(Map<String, dynamic> json) {
    return ReportModel(
      id: (json['id'] as num).toInt(),
      storeId: (json['store_id'] as num).toInt(),
      orderId: (json['order_id'] as num).toInt(),
      reason: (json['reason'] as String?) ?? '',
      description: json['description'] as String?,
      photoUrl: json['photo_url'] as String?,
      status: (json['status'] as String?) ?? AppConstants.reportStatusPending,
      createdAt: DateTime.parse(json['created_at'] as String),
      orderCode: json['order_code'] as String?,
      buyerName: json['buyer_name'] as String?,
      store: json['store'] is Map<String, dynamic>
          ? StoreModel.fromJson(json['store'] as Map<String, dynamic>)
          : null,
    );
  }
}
