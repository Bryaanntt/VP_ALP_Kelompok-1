import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/api_exception.dart';
import '../../domain/models/buyer_impact_model.dart';
import '../../domain/models/order_model.dart';
import '../../domain/models/pagination_meta.dart';
import '../../domain/models/rating_model.dart';
import '../../domain/models/report_model.dart';
import '../../domain/models/store_model.dart';
import '../../domain/usecases/buyer_order_usecase.dart';
import 'auth_viewmodel.dart';

// ViewModel pesanan aktif/riwayat, tiket ambil, rating, laporan, dan ulasan lapak Pembeli.
class BuyerOrderViewModel extends ChangeNotifier {
  final BuyerOrderUseCase buyerOrderUseCase;
  final AuthViewModel authViewModel;

  // State daftar pesanan & filter tab aktif/riwayat
  List<OrderModel> _orders = const [];
  PaginationMeta? _ordersMeta;
  String _selectedStatus = 'active';
  String _selectedFilter = 'all';

  // State halaman detail tiket pesanan
  OrderModel? _selectedOrder;

  // State halaman ulasan publik suatu lapak
  StoreModel? _reviewedStore;
  RatingSummaryModel? _ratingSummary;
  List<RatingModel> _storeRatings = const [];
  PaginationMeta? _ratingsMeta;
  String _selectedRatingFilter = 'all';

  bool _isLoadingOrders = false;
  bool _isLoadingMoreOrders = false;
  bool _isLoadingDetail = false;
  bool _isSubmitting = false;
  bool _isLoadingRatings = false;
  bool _isLoadingMoreRatings = false;
  String? _errorMessage;

  BuyerOrderViewModel({
    required this.buyerOrderUseCase,
    required this.authViewModel,
  });

  List<OrderModel> get orders => _orders;
  // Baca angka impact langsung dari AuthRepository (SSOT) biar selalu sinkron dengan halaman Profil
  BuyerImpactModel? get impact => authViewModel.currentUser?.impact;
  PaginationMeta? get ordersMeta => _ordersMeta;
  String get selectedStatus => _selectedStatus;
  String get selectedFilter => _selectedFilter;
  OrderModel? get selectedOrder => _selectedOrder;

  StoreModel? get reviewedStore => _reviewedStore;
  RatingSummaryModel? get ratingSummary => _ratingSummary;
  List<RatingModel> get storeRatings => _storeRatings;
  PaginationMeta? get ratingsMeta => _ratingsMeta;
  String get selectedRatingFilter => _selectedRatingFilter;

  bool get isLoadingOrders => _isLoadingOrders;
  bool get isLoadingMoreOrders => _isLoadingMoreOrders;
  bool get isLoadingDetail => _isLoadingDetail;
  bool get isSubmitting => _isSubmitting;
  bool get isLoadingRatings => _isLoadingRatings;
  bool get isLoadingMoreRatings => _isLoadingMoreRatings;
  String? get errorMessage => _errorMessage;

  bool get hasMoreOrders => _ordersMeta?.hasNextPage ?? false;
  bool get hasMoreRatings => _ratingsMeta?.hasNextPage ?? false;

  // Ambil daftar pesanan sesuai tab aktif/riwayat & sync impact ke profil
  Future<void> loadOrders({bool resetPage = true}) async {
    if (resetPage) {
      _isLoadingOrders = true;
      _errorMessage = null;
    } else {
      if (_isLoadingOrders || _isLoadingMoreOrders || !hasMoreOrders) return;
      _isLoadingMoreOrders = true;
    }
    notifyListeners();

    final targetPage = resetPage ? 1 : ((_ordersMeta?.currentPage ?? 1) + 1);

    try {
      final result = await buyerOrderUseCase.getBuyerOrders(
        status: _selectedStatus,
        filter: _selectedFilter,
        page: targetPage,
      );

      if (resetPage) {
        _orders = result.orders;
      } else {
        _orders = [..._orders, ...result.orders];
      }
      _ordersMeta = result.meta;

      // Beri tahu AuthViewModel supaya angka hemat di halaman Profil ikut berubah
      authViewModel.syncFromRepository();
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat daftar pesanan.';
    } finally {
      _isLoadingOrders = false;
      _isLoadingMoreOrders = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreOrders() => loadOrders(resetPage: false);

  Future<void> setStatusTab(String status) {
    _selectedStatus = status;
    if (status == 'active') {
      _selectedFilter = 'all';
    }
    return loadOrders(resetPage: true);
  }

  Future<void> setHistoryFilter(String filter) {
    _selectedFilter = filter;
    return loadOrders(resetPage: true);
  }

  // Ambil detail 1 pesanan (juga dipakai sebelum tombol "Pesan Lagi")
  Future<OrderModel?> loadOrderDetail(int orderId) async {
    _isLoadingDetail = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _selectedOrder = await buyerOrderUseCase.getBuyerOrderDetail(orderId);
      return _selectedOrder;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } catch (_) {
      _errorMessage = 'Gagal memuat detail pesanan.';
      return null;
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  // Perpanjang batas waktu ambil +45 menit
  Future<bool> extendOrder(int orderId) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await buyerOrderUseCase.extendOrder(orderId);

      _updateLocalOrder(
        orderId,
        (order) => order.copyWith(
          pickupExpiresAt: result.pickupExpiresAt,
          isExtended: result.isExtended,
          canExtend: result.canExtend,
        ),
      );
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal memperpanjang waktu pengambilan.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // Batalkan pesanan aktif
  Future<bool> cancelOrder(int orderId) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await buyerOrderUseCase.cancelOrder(orderId);

      _updateLocalOrder(
        orderId,
        (order) => order.copyWith(
          status: AppConstants.orderStatusCancelled,
          cancelledBy: AppConstants.roleBuyer,
          canExtend: false,
        ),
      );

      // Kalau lagi buka tab Aktif, keluarkan pesanan yang baru dibatalkan dari list
      if (_selectedStatus == 'active') {
        _orders = _orders.where((order) => order.id != orderId).toList();
      }
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal membatalkan pesanan.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // Kirim rating untuk pesanan yang sudah selesai
  Future<RatingModel?> submitRating({
    required int orderId,
    required int rating,
    List<String> tags = const [],
    String? comment,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final createdRating = await buyerOrderUseCase.submitStoreRating(
        orderId: orderId,
        rating: rating,
        tags: tags,
        comment: comment,
      );

      _updateLocalOrder(
        orderId,
        (order) => order.copyWith(
          hasRated: true,
          userRating: rating,
        ),
      );
      return createdRating;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } catch (_) {
      _errorMessage = 'Gagal mengirim ulasan.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // Kirim laporan kendala dari riwayat pesanan
  Future<ReportModel?> submitReport({
    required int orderId,
    required String reason,
    String? description,
    String? photoPath,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final createdReport = await buyerOrderUseCase.submitStoreReport(
        orderId: orderId,
        reason: reason,
        description: description,
        photoPath: photoPath,
      );

      _updateLocalOrder(
        orderId,
        (order) => order.copyWith(hasReported: true),
      );
      return createdReport;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } catch (_) {
      _errorMessage = 'Gagal mengirim laporan kendala.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // Ambil daftar ulasan publik & statistik bintang milik 1 lapak
  Future<void> loadStoreRatings({
    required int storeId,
    String? ratingFilter,
    bool resetPage = true,
  }) async {
    if (ratingFilter != null) {
      _selectedRatingFilter = ratingFilter;
    }

    if (resetPage) {
      _isLoadingRatings = true;
      _errorMessage = null;
    } else {
      if (_isLoadingRatings || _isLoadingMoreRatings || !hasMoreRatings) return;
      _isLoadingMoreRatings = true;
    }
    notifyListeners();

    final targetPage = resetPage ? 1 : ((_ratingsMeta?.currentPage ?? 1) + 1);

    try {
      final result = await buyerOrderUseCase.getStoreRatings(
        storeId: storeId,
        ratingFilter: _selectedRatingFilter,
        page: targetPage,
      );

      _reviewedStore = result.store;
      _ratingSummary = result.summary;
      _ratingsMeta = result.meta;

      if (resetPage) {
        _storeRatings = result.ratings;
      } else {
        _storeRatings = [..._storeRatings, ...result.ratings];
      }
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat ulasan lapak.';
    } finally {
      _isLoadingRatings = false;
      _isLoadingMoreRatings = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreStoreRatings(int storeId) {
    return loadStoreRatings(storeId: storeId, resetPage: false);
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  // Update 1 pesanan di detail sekaligus di daftar lokal biar UI langsung berubah
  void _updateLocalOrder(
    int orderId,
    OrderModel Function(OrderModel current) updater,
  ) {
    if (_selectedOrder != null && _selectedOrder!.id == orderId) {
      _selectedOrder = updater(_selectedOrder!);
    }

    _orders = _orders.map((order) {
      return order.id == orderId ? updater(order) : order;
    }).toList();
  }
}
