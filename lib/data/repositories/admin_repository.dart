import '../../core/constants/api_endpoints.dart';
import '../../domain/models/pagination_meta.dart';
import '../../domain/models/report_model.dart';
import '../services/api_client.dart';
import 'auth_repository.dart';

// Gabungan hasil daftar laporan Admin (#26) + hitungan laporan masuk + pagination.
class AdminReportListResult {
  final AdminReportSummary summary;
  final List<ReportModel> reports;
  final PaginationMeta meta;

  const AdminReportListResult({
    required this.summary,
    required this.reports,
    required this.meta,
  });
}

// Repository khusus panel Admin untuk pantau laporan kendala (#26 & #27).
class AdminRepository {
  final ApiClient apiClient;
  final AuthRepository authRepository;

  AdminRepository({
    required this.apiClient,
    required this.authRepository,
  });

  // #26 Ambil daftar & hitungan laporan masuk (bisa filter status dan alasan)
  Future<AdminReportListResult> getReports({
    String status = 'all',
    String? reason,
    int page = 1,
    int limit = 10,
  }) async {
    final response = await authRepository.runAuthenticated(
      (token) => apiClient.get(
        ApiEndpoints.adminReports,
        queryParams: {
          'status': status,
          'reason': reason,
          'page': page,
          'limit': limit,
        },
        authToken: token,
      ),
    );

    final summary = AdminReportSummary.fromJson(
      (response['summary'] as Map<String, dynamic>?) ?? const {},
    );
    final rawList = (response['data'] as List?) ?? const [];
    final reports = rawList
        .whereType<Map<String, dynamic>>()
        .map(ReportModel.fromJson)
        .toList();
    final meta = PaginationMeta.fromJson(
      (response['meta'] as Map<String, dynamic>?) ?? const {},
    );

    return AdminReportListResult(
      summary: summary,
      reports: reports,
      meta: meta,
    );
  }

  // #27 Ambil detail 1 laporan beserta data toko dan ratingnya
  Future<ReportModel> getReportDetail(int reportId) async {
    final response = await authRepository.runAuthenticated(
      (token) => apiClient.get(
        ApiEndpoints.adminReportDetail(reportId),
        authToken: token,
      ),
    );

    return ReportModel.fromJson(response['data'] as Map<String, dynamic>);
  }
}
