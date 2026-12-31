import '../../core/constants/api_endpoints.dart';
import '../../core/constants/app_constants.dart';
import '../../domain/models/pagination_meta.dart';
import '../../domain/models/seller_dashboard_model.dart';
import '../../domain/models/seller_order_model.dart';
import '../../domain/models/store_model.dart';
import '../services/api_client.dart';
import 'auth_repository.dart';

// Gabungan hasil daftar pesanan lapak (#19) + ringkasan omzet + pagination.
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

// Hasil konfirmasi pembayaran lunas di lapak (#21).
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

// Repository murni untuk data pesanan lapak, dasbor, & profil lapak Penjual (#19-#24).
// Validasi kode PL-XXXX, metode bayar, & kecamatan dilakukan di UseCase Penjual.
class SellerRepository {
  final ApiClient apiClient;
  final AuthRepository authRepository;

  SellerRepository({
    required this.apiClient,
    required this.authRepository,
  });

  // #19 Ambil daftar pesanan masuk / riwayat lapak + ringkasan omzet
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
          'search': search,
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

  // #20 Cek validitas kode ambil PL-XXXX ke server
  Future<SellerOrderModel> checkPickupCode(String orderCode) async {
    final response = await authRepository.runAuthenticated(
      (token) => apiClient.get(
        ApiEndpoints.checkPickupCode(orderCode),
        authToken: token,
      ),
    );

    return SellerOrderModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  // #21 Konfirmasi serah terima barang & pembayaran lunas
  Future<VerifyOrderResult> verifyAndCompleteOrder({
    required String orderCode,
    required String paymentMethod,
  }) async {
    final response = await authRepository.runAuthenticated(
      (token) => apiClient.patch(
        ApiEndpoints.verifyOrder(orderCode),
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

  // #22 Ambil profil lapak, KPI dasbor, & daftar stok produk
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

    // Sync profil lapak terbaru ke AuthRepository
    authRepository.syncLocalStore(dashboard.store);
    return dashboard;
  }

  // #23 Edit profil lapak (nama, alamat, kecamatan, jam buka, link maps)
  Future<StoreModel> updateStoreProfile({
    String? storeName,
    String? address,
    String? district,
    String? pickupHours,
    String? mapsUrl,
  }) async {
    final body = <String, dynamic>{};
    if (storeName != null) body['store_name'] = storeName;
    if (address != null) body['address'] = address;
    if (district != null) body['district'] = district;
    if (pickupHours != null) body['pickup_hours'] = pickupHours;
    if (mapsUrl != null) body['maps_url'] = mapsUrl;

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

  // #24 Buka atau tutup lapak sementara lalu sync status baru ke AuthRepository (SSOT)
  Future<void> toggleStoreStatus({required bool isOpen}) async {
    final response = await authRepository.runAuthenticated(
      (token) => apiClient.patch(
        ApiEndpoints.sellerStoreStatus,
        body: {'is_open': isOpen},
        authToken: token,
      ),
    );

    final data = response['data'] as Map<String, dynamic>;
    final updatedIsOpen = (data['is_open'] as bool?) ?? isOpen;

    final currentStore = authRepository.currentUser?.store;
    if (currentStore != null) {
      authRepository.syncLocalStore(
        currentStore.copyWith(isOpen: updatedIsOpen),
      );
    }
  }
}
