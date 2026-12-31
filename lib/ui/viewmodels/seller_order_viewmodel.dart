import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/api_exception.dart';
import '../../domain/models/pagination_meta.dart';
import '../../domain/models/seller_order_model.dart';
import '../../domain/usecases/seller_order_usecase.dart';

// ViewModel pesanan masuk, cek kode PL-XXXX, dan konfirmasi bayar lunas Penjual.
class SellerOrderViewModel extends ChangeNotifier {
  final SellerOrderUseCase sellerOrderUseCase;

  SellerOrderSummary? _summary;
  List<SellerOrderModel> _orders = const [];
  PaginationMeta? _meta;

  String _selectedStatus = AppConstants.orderStatusReadyPickup;
  String _selectedPeriod = 'week';
  String _searchQuery = '';

  SellerOrderModel? _checkedOrder;

  bool _isLoadingOrders = false;
  bool _isLoadingMore = false;
  bool _isCheckingCode = false;
  bool _isVerifying = false;
  String? _errorMessage;
  String? _lastErrorCode;

  SellerOrderViewModel({required this.sellerOrderUseCase});

  SellerOrderSummary? get summary => _summary;
  List<SellerOrderModel> get orders => _orders;
  PaginationMeta? get meta => _meta;
  String get selectedStatus => _selectedStatus;
  String get selectedPeriod => _selectedPeriod;
  String get searchQuery => _searchQuery;
  SellerOrderModel? get checkedOrder => _checkedOrder;

  bool get isLoadingOrders => _isLoadingOrders;
  bool get isLoadingMore => _isLoadingMore;
  bool get isCheckingCode => _isCheckingCode;
  bool get isVerifying => _isVerifying;
  String? get errorMessage => _errorMessage;
  String? get lastErrorCode => _lastErrorCode;

  bool get hasNextPage => _meta?.hasNextPage ?? false;

  // Ambil daftar pesanan lapak sesuai status, periode, & kata kunci pencarian
  Future<void> loadOrders({bool resetPage = true}) async {
    if (resetPage) {
      _isLoadingOrders = true;
      _clearErrorState();
    } else {
      if (_isLoadingOrders || _isLoadingMore || !hasNextPage) return;
      _isLoadingMore = true;
    }
    notifyListeners();

    final targetPage = resetPage ? 1 : ((_meta?.currentPage ?? 1) + 1);

    try {
      final result = await sellerOrderUseCase.getSellerOrders(
        status: _selectedStatus,
        period: _selectedPeriod,
        search: _searchQuery,
        page: targetPage,
      );

      _summary = result.summary;
      _meta = result.meta;
      if (resetPage) {
        _orders = result.orders;
      } else {
        _orders = [..._orders, ...result.orders];
      }
    } on ApiException catch (error) {
      _setErrorFromException(error);
    } catch (_) {
      _errorMessage = 'Gagal memuat daftar pesanan lapak.';
    } finally {
      _isLoadingOrders = false;
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreOrders() => loadOrders(resetPage: false);

  Future<void> setStatusFilter(String status) {
    _selectedStatus = status;
    return loadOrders(resetPage: true);
  }

  Future<void> setPeriodFilter(String period) {
    _selectedPeriod = period;
    return loadOrders(resetPage: true);
  }

  Future<void> setSearchQuery(String query) {
    _searchQuery = query.trim();
    return loadOrders(resetPage: true);
  }

  // Cek validitas kode ambil PL-XXXX sebelum penjual terima pembayaran
  Future<SellerOrderModel?> checkPickupCode(String orderCode) async {
    _isCheckingCode = true;
    _checkedOrder = null;
    _clearErrorState();
    notifyListeners();

    try {
      _checkedOrder = await sellerOrderUseCase.checkPickupCode(orderCode);
      return _checkedOrder;
    } on ApiException catch (error) {
      _setErrorFromException(error);
      return null;
    } catch (_) {
      _errorMessage = 'Gagal memeriksa kode pesanan.';
      return null;
    } finally {
      _isCheckingCode = false;
      notifyListeners();
    }
  }

  // Konfirmasi barang sudah diserahkan & pembayaran lunas (tunai / qris_lapak)
  Future<bool> verifyAndCompleteOrder({
    required String orderCode,
    required String paymentMethod,
  }) async {
    _isVerifying = true;
    _clearErrorState();
    notifyListeners();

    try {
      final result = await sellerOrderUseCase.verifyAndCompleteOrder(
        orderCode: orderCode,
        paymentMethod: paymentMethod,
      );

      final normalizedCode = orderCode.trim().toUpperCase();

      if (_checkedOrder != null &&
          _checkedOrder!.orderCode.toUpperCase() == normalizedCode) {
        _checkedOrder = _checkedOrder!.copyWith(
          status: result.status,
          paymentMethod: result.paymentMethod,
          verifiedAt: result.verifiedAt,
        );
      }

      // Keluarkan dari tab Siap Diambil kalau sedang buka tab tersebut
      if (_selectedStatus == AppConstants.orderStatusReadyPickup) {
        _orders = _orders
            .where((order) => order.orderCode.toUpperCase() != normalizedCode)
            .toList();
      } else {
        _orders = _orders.map((order) {
          if (order.orderCode.toUpperCase() != normalizedCode) return order;
          return order.copyWith(
            status: result.status,
            paymentMethod: result.paymentMethod,
            verifiedAt: result.verifiedAt,
          );
        }).toList();
      }

      return true;
    } on ApiException catch (error) {
      _setErrorFromException(error);
      return false;
    } catch (_) {
      _errorMessage = 'Gagal memverifikasi pembayaran pesanan.';
      return false;
    } finally {
      _isVerifying = false;
      notifyListeners();
    }
  }

  void clearCheckedOrder() {
    _checkedOrder = null;
    _clearErrorState();
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null && _lastErrorCode == null) return;
    _clearErrorState();
    notifyListeners();
  }

  void _setErrorFromException(ApiException error) {
    _errorMessage = error.message;
    _lastErrorCode = error.errorCode;
  }

  void _clearErrorState() {
    _errorMessage = null;
    _lastErrorCode = null;
  }
}
