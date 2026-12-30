import 'package:flutter/foundation.dart';

import '../../core/errors/api_exception.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/buyer_order_repository.dart';
import '../../domain/models/pagination_meta.dart';
import '../../domain/models/rating_model.dart';
import '../../domain/models/report_model.dart';

// ViewModel panel Admin untuk melihat hitungan laporan, daftar laporan, info toko, dan ratingnya.
class AdminViewModel extends ChangeNotifier {
  final AdminRepository adminRepository;
  final BuyerOrderRepository buyerOrderRepository;

  AdminReportSummary? _summary;
  List<ReportModel> _reports = const [];
  PaginationMeta? _meta;

  String _selectedStatus = 'all';
  String? _selectedReason;

  // Data detail laporan yang sedang dibuka + ulasan toko yang dilaporkan
  ReportModel? _selectedReport;
  RatingSummaryModel? _storeRatingSummary;
  List<RatingModel> _storeRatings = const [];

  bool _isLoadingReports = false;
  bool _isLoadingMore = false;
  bool _isLoadingDetail = false;
  String? _errorMessage;

  AdminViewModel({
    required this.adminRepository,
    required this.buyerOrderRepository,
  });

  AdminReportSummary? get summary => _summary;
  List<ReportModel> get reports => _reports;
  PaginationMeta? get meta => _meta;
  String get selectedStatus => _selectedStatus;
  String? get selectedReason => _selectedReason;

  ReportModel? get selectedReport => _selectedReport;
  RatingSummaryModel? get storeRatingSummary => _storeRatingSummary;
  List<RatingModel> get storeRatings => _storeRatings;

  bool get isLoadingReports => _isLoadingReports;
  bool get isLoadingMore => _isLoadingMore;
  bool get isLoadingDetail => _isLoadingDetail;
  String? get errorMessage => _errorMessage;

  bool get hasNextPage => _meta?.hasNextPage ?? false;

  // Ambil daftar laporan masuk + hitungannya sesuai filter aktif
  Future<void> loadReports({bool resetPage = true}) async {
    if (resetPage) {
      _isLoadingReports = true;
      _errorMessage = null;
    } else {
      if (_isLoadingReports || _isLoadingMore || !hasNextPage) return;
      _isLoadingMore = true;
    }
    notifyListeners();

    final targetPage = resetPage ? 1 : ((_meta?.currentPage ?? 1) + 1);

    try {
      final result = await adminRepository.getReports(
        status: _selectedStatus,
        reason: _selectedReason,
        page: targetPage,
      );

      _summary = result.summary;
      _meta = result.meta;
      if (resetPage) {
        _reports = result.reports;
      } else {
        _reports = [..._reports, ...result.reports];
      }
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat daftar laporan masuk.';
    } finally {
      _isLoadingReports = false;
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreReports() => loadReports(resetPage: false);

  Future<void> setStatusFilter(String status) {
    _selectedStatus = status;
    return loadReports(resetPage: true);
  }

  Future<void> setReasonFilter(String? reason) {
    _selectedReason = reason;
    return loadReports(resetPage: true);
  }

  // Ambil detail 1 laporan sekaligus rating & ulasan toko yang dilaporkan
  Future<void> loadReportDetail(int reportId) async {
    _isLoadingDetail = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final report = await adminRepository.getReportDetail(reportId);
      _selectedReport = report;

      final ratingResult = await buyerOrderRepository.getStoreRatings(
        storeId: report.storeId,
        page: 1,
      );
      _storeRatingSummary = ratingResult.summary;
      _storeRatings = ratingResult.ratings;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat detail laporan dan rating lapak.';
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  void clearSelectedReport() {
    _selectedReport = null;
    _storeRatingSummary = null;
    _storeRatings = const [];
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }
}
