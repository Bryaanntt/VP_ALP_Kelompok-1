import '../../core/constants/api_endpoints.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/api_exception.dart';
import '../../domain/models/pagination_meta.dart';
import '../../domain/models/seller_dashboard_model.dart';
import '../../domain/models/seller_order_model.dart';
import '../../domain/models/store_model.dart';
import '../services/api_client.dart';
import 'auth_repository.dart';

/// Wadah hasil daftar pesanan Penjual (#19) beserta ringkasan omzet & paginasi.
class SellerOrderListResult {
  final SellerOrderSummary summary;
  final List<SellerOrderModel> orders;
  final PaginationMeta meta;

  const SellerOrderListResult({
    required this.summary,
    required this.orders,
    required this.meta,
  });
}

/// Wadah hasil konfirmasi lunas & serah terima barang di lapak (#21).
class VerifyOrderResult {
  final String status;
  final String paymentMethod;
  final DateTime verifiedAt;

  const VerifyOrderResult({
    required this.status,
    required this.paymentMethod,
    required this.verifiedAt,
  });
}

/// Repository operasional lapak dan verifikasi pesanan di sisi Mitra Penjual.
///
/// Mencakup 6 endpoint:
/// - #19 list seller orders (pesanan masuk / riwayat + ringkasan omzet)
/// - #20 check pickup code (validasi kode PL-XXXX sebelum terima uang)
/// - #21 verify and complete order (konfirmasi lunas tunai / qris_lapak)
/// - #22 get seller dashboard (profil lapak + KPI + daftar stok produk)
/// - #23 update store profile (edit nama, alamat, kecamatan, jam, maps)
/// - #24 toggle store status (buka / tutup lapak sementara)
class SellerRepository {
  final ApiClient apiClient;
  final AuthRepository authRepository;

  SellerRepository({
    required this.apiClient,
    required this.authRepository,
  });

  /// #19 Mengambil daftar pesanan lapak berdasarkan status, periode waktu, dan pencarian kode/nama.
  Future<SellerOrderListResult> getSellerOrders({
    String status = AppConstants.orderStatusReadyPickup,
    String period = 'week',
    String? search,
    int page = 1,
    int limit = 10,
  }) async {
    final response = await authRepository.runAuthenticated(
      (token) => apiClient.get(
        ApiEndpoints.sellerOrders,
        queryParams: {
          'status': status,
          'period': period,
          'search': search?.trim(),
          'page': page,
          'limit': limit,
        },
        authToken: token,
      ),
    );

    final summary = SellerOrderSummary.fromJson(
      (response['summary'] as Map<String, dynamic>?) ?? const {},
    );
    final rawList = (response['data'] as List?) ?? const [];
    final orders = rawList
        .whereType<Map<String, dynamic>>()
        .map(SellerOrderModel.fromJson)
        .toList();
    final meta = PaginationMeta.fromJson(
      (response['meta'] as Map<String, dynamic>?) ?? const {},
    );

    return SellerOrderListResult(
      summary: summary,
      orders: orders,
      meta: meta,
    );
  }

  /// #20 Memvalidasi kode pengambilan `PL-XXXX` yang ditunjukkan pembeli di lapak.
  Future<SellerOrderModel> checkPickupCode(String orderCode) async {
    final normalizedCode = orderCode.trim().toUpperCase();
    if (normalizedCode.isEmpty) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Masukkan kode pesanan terlebih dahulu.',
      );
    }

    final response = await authRepository.runAuthenticated(
      (token) => apiClient.get(
        ApiEndpoints.checkPickupCode(normalizedCode),
        authToken: token,
      ),
    );

    return SellerOrderModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// #21 Mengonfirmasi barang sudah diserahkan dan pembayaran lunas (`tunai` atau `qris_lapak`).
  Future<VerifyOrderResult> verifyAndCompleteOrder({
    required String orderCode,
    required String paymentMethod,
  }) async {
    final normalizedCode = orderCode.trim().toUpperCase();
    if (normalizedCode.isEmpty) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Kode pesanan tidak boleh kosong.',
      );
    }
    if (paymentMethod != AppConstants.paymentMethodTunai &&
        paymentMethod != AppConstants.paymentMethodQrisLapak) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Metode pembayaran harus tunai atau qris_lapak.',
      );
    }

    final response = await authRepository.runAuthenticated(
      (token) => apiClient.patch(
        ApiEndpoints.verifyOrder(normalizedCode),
        body: {'payment_method': paymentMethod},
        authToken: token,
      ),
    );

    final data = response['data'] as Map<String, dynamic>;
    return VerifyOrderResult(
      status: (data['status'] as String?) ?? AppConstants.orderStatusCompleted,
      paymentMethod: (data['payment_method'] as String?) ?? paymentMethod,
      verifiedAt: DateTime.parse(data['verified_at'] as String),
    );
  }

  /// #22 Mengambil profil lapak, angka KPI dasbor, dan seluruh daftar stok produk lapak.
  Future<SellerDashboardModel> getSellerDashboard() async {
    final response = await authRepository.runAuthenticated(
      (token) => apiClient.get(
        ApiEndpoints.sellerDashboard,
        authToken: token,
      ),
    );

    final dashboard = SellerDashboardModel.fromJson(
      response['data'] as Map<String, dynamic>,
    );

    // Sinkronkan profil lapak terbaru ke AuthRepository (SSOT sesi).
    authRepository.syncLocalStore(dashboard.store);
    return dashboard;
  }

  /// #23 Memperbarui profil lapak penjual (nama, alamat, kecamatan, jam buka, link maps).
  Future<StoreModel> updateStoreProfile({
    String? storeName,
    String? address,
    String? district,
    String? pickupHours,
    String? mapsUrl,
  }) async {
    final body = <String, dynamic>{};

    if (storeName != null && storeName.trim().isNotEmpty) {
      body['store_name'] = storeName.trim();
    }
    if (address != null && address.trim().isNotEmpty) {
      body['address'] = address.trim();
    }
    if (district != null && district.trim().isNotEmpty) {
      final validDistrict = _matchValidDistrict(district);
      if (validDistrict == null) {
        throw const ApiException(
          statusCode: 422,
          errorCode: 'VALIDATION_ERROR',
          message: 'Pilih kecamatan Makassar yang valid.',
        );
      }
      body['district'] = validDistrict;
    }
    if (pickupHours != null && pickupHours.trim().isNotEmpty) {
      body['pickup_hours'] = pickupHours.trim();
    }
    if (mapsUrl != null) {
      body['maps_url'] = mapsUrl.trim();
    }

    if (body.isEmpty) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Minimal ubah satu informasi profil lapak.',
      );
    }

    final response = await authRepository.runAuthenticated(
      (token) => apiClient.patch(
        ApiEndpoints.sellerStore,
        body: body,
        authToken: token,
      ),
    );

    final updatedStore = StoreModel.fromJson(
      response['data'] as Map<String, dynamic>,
    );
    authRepository.syncLocalStore(updatedStore);
    return updatedStore;
  }

  /// #24 Mengubah status buka atau tutup sementara lapak (`is_open`).
  Future<bool> toggleStoreStatus({required bool isOpen}) async {
    final response = await authRepository.runAuthenticated(
      (token) => apiClient.patch(
        ApiEndpoints.sellerStoreStatus,
        body: {'is_open': isOpen},
        authToken: token,
      ),
    );

    final data = response['data'] as Map<String, dynamic>;
    final updatedIsOpen = (data['is_open'] as bool?) ?? isOpen;

    // Sinkronkan status is_open ke cache lapak di AuthRepository (SSOT).
    final currentStore = authRepository.currentUser?.store;
    if (currentStore != null) {
      authRepository.syncLocalStore(
        currentStore.copyWith(isOpen: updatedIsOpen),
      );
    }

    return updatedIsOpen;
  }

  String? _matchValidDistrict(String input) {
    final lower = input.trim().toLowerCase();
    for (final district in AppConstants.makassarDistricts) {
      if (district.toLowerCase() == lower) {
        return district;
      }
    }
    return null;
  }
}
