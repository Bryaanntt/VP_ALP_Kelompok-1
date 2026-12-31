import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/buyer_order_repository.dart';
import '../models/rating_model.dart';
import '../models/report_model.dart';

// Gabungan detail 1 laporan (dari AdminRepository) + rating tokonya (dari BuyerOrderRepository).
class AdminReportDetailResult {
  final ReportModel report;
  final RatingSummaryModel storeRatingSummary;
  final List<RatingModel> storeRatings;

  const AdminReportDetailResult({
    required this.report,
    required this.storeRatingSummary,
    required this.storeRatings,
  });
}

// UseCase perantara AdminViewModel <-> AdminRepository & BuyerOrderRepository.
class AdminUseCase {
  final AdminRepository adminRepository;
  final BuyerOrderRepository buyerOrderRepository;

  const AdminUseCase({
    required this.adminRepository,
    required this.buyerOrderRepository,
  });

  // Ambil daftar laporan masuk + ringkasan hitungannya
  Future<AdminReportListResult> getReports({
    String status = 'all',
    String? reason,
    int page = 1,
    int limit = 10,
  }) {
    return adminRepository.getReports(
      status: status,
      reason: reason,
      page: page,
      limit: limit,
    );
  }

  // Ambil detail laporan sekaligus ulasan & statistik bintang toko yang dilaporkan
  Future<AdminReportDetailResult> getReportDetailWithRatings(
    int reportId,
  ) async {
    final report = await adminRepository.getReportDetail(reportId);
    final ratingResult = await buyerOrderRepository.getStoreRatings(
      storeId: report.storeId,
      page: 1,
    );

    return AdminReportDetailResult(
      report: report,
      storeRatingSummary: ratingResult.summary,
      storeRatings: ratingResult.ratings,
    );
  }
}

