import 'dart:io';

import '../../core/constants/api_endpoints.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/api_exception.dart';
import '../../domain/models/buyer_impact_model.dart';
import '../../domain/models/cart_item_model.dart';
import '../../domain/models/order_model.dart';
import '../../domain/models/pagination_meta.dart';
import '../../domain/models/rating_model.dart';
import '../../domain/models/report_model.dart';
import '../../domain/models/store_model.dart';
import '../services/api_client.dart';
import 'auth_repository.dart';

// Gabungan hasil daftar pesanan Pembeli (#12) + ringkasan hemat + pagination.
class BuyerOrderListResult {
  final List<OrderModel> orders;
  final BuyerImpactModel impact;
  final PaginationMeta meta;

  const BuyerOrderListResult({
    required this.orders,
    required this.impact,
    required this.meta,
  });
}

// Hasil perpanjangan waktu ambil +45 menit (#14).
class ExtendOrderResult {
  final DateTime pickupExpiresAt;
  final bool isExtended;
  final bool canExtend;

  const ExtendOrderResult({
    required this.pickupExpiresAt,
    required this.isExtended,
    required this.canExtend,
  });
}

// Gabungan hasil ulasan lapak (#17) + profil lapak + statistik bintang + pagination.
class StoreRatingListResult {
  final StoreModel store;
  final RatingSummaryModel summary;
  final List<RatingModel> ratings;
  final PaginationMeta meta;

  const StoreRatingListResult({
    required this.store,
    required this.summary,
    required this.ratings,
    required this.meta,
  });
}

// Repository untuk pesanan, rating, ulasan lapak, dan laporan di sisi Pembeli (#11-#18).
class BuyerOrderRepository {
  final ApiClient apiClient;
  final AuthRepository authRepository;

  BuyerOrderRepository({
    required this.apiClient,
    required this.authRepository,
  });

  // #11 Checkout multi-item dari 1 lapak
  Future<OrderModel> createOrder({
    required int storeId,
    required List<CartItemModel> items,
  }) async {
    if (items.isEmpty) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Keranjang masih kosong. Pilih minimal 1 produk.',
      );
    }
    if (items.any((item) => item.quantity < 1)) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Jumlah setiap produk minimal 1.',
      );
    }

    final response = await authRepository.runAuthenticated(
      (token) => apiClient.post(
        ApiEndpoints.orders,
        body: {
          'store_id': storeId,
          'items': items.map((item) => item.toOrderRequestJson()).toList(),
        },
        authToken: token,
      ),
    );

    return OrderModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  // #12 Ambil daftar pesanan Pembeli (aktif / riwayat) sekaligus sync angka hemat ke user aktif
  Future<BuyerOrderListResult> getBuyerOrders({
    String status = 'active',
    String filter = 'all',
    int page = 1,
    int limit = 10,
  }) async {
    final response = await authRepository.runAuthenticated(
      (token) => apiClient.get(
        ApiEndpoints.orders,
        queryParams: {
          'status': status,
          'filter': filter,
          'page': page,
          'limit': limit,
        },
        authToken: token,
      ),
    );

    final rawList = (response['data'] as List?) ?? const [];
    final orders = rawList
        .whereType<Map<String, dynamic>>()
        .map(OrderModel.fromJson)
        .toList();

    final impact = BuyerImpactModel.fromJson(
      (response['impact'] as Map<String, dynamic>?) ?? const {},
    );
    final meta = PaginationMeta.fromJson(
      (response['meta'] as Map<String, dynamic>?) ?? const {},
    );

    // Sync angka hemat ke AuthRepository biar halaman Profil ikut terbarui
    authRepository.syncLocalBuyerImpact(impact);

    return BuyerOrderListResult(
      orders: orders,
      impact: impact,
      meta: meta,
    );
  }

  // #13 Ambil detail 1 pesanan (kode PL-XXXX, daftar barang, WA & Maps lapak)
  Future<OrderModel> getBuyerOrderDetail(int orderId) async {
    final response = await authRepository.runAuthenticated(
      (token) => apiClient.get(
        ApiEndpoints.orderDetail(orderId),
        authToken: token,
      ),
    );

    return OrderModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  // #14 Perpanjang batas waktu ambil +45 menit (maks 1x saat sisa <= 15 menit)
  Future<ExtendOrderResult> extendOrder(int orderId) async {
    final response = await authRepository.runAuthenticated(
      (token) => apiClient.patch(
        ApiEndpoints.extendOrder(orderId),
        authToken: token,
      ),
    );

    final data = response['data'] as Map<String, dynamic>;
    return ExtendOrderResult(
      pickupExpiresAt: DateTime.parse(data['pickup_expires_at'] as String),
      isExtended: (data['is_extended'] as bool?) ?? true,
      canExtend: (data['can_extend'] as bool?) ?? false,
    );
  }

  // #15 Batalkan pesanan aktif (stok dikembalikan server)
  Future<void> cancelOrder(int orderId) async {
    await authRepository.runAuthenticated(
      (token) => apiClient.patch(
        ApiEndpoints.cancelOrder(orderId),
        authToken: token,
      ),
    );
  }

  // #16 Kirim rating bintang (1-5), tag, & komentar opsional untuk pesanan selesai
  Future<RatingModel> submitStoreRating({
    required int orderId,
    required int rating,
    List<String> tags = const [],
    String? comment,
  }) async {
    if (rating < 1 || rating > 5) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Rating harus bernilai antara 1 sampai 5.',
      );
    }

    final body = <String, dynamic>{'rating': rating};
    if (tags.isNotEmpty) {
      body['tags'] = tags;
    }
    if (comment != null && comment.trim().isNotEmpty) {
      body['comment'] = comment.trim();
    }

    final response = await authRepository.runAuthenticated(
      (token) => apiClient.post(
        ApiEndpoints.orderRating(orderId),
        body: body,
        authToken: token,
      ),
    );

    return RatingModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  // #17 Ambil daftar ulasan publik & statistik bintang lapak (tanpa login)
  Future<StoreRatingListResult> getStoreRatings({
    required int storeId,
    String ratingFilter = 'all',
    int page = 1,
    int limit = 10,
  }) async {
    final response = await apiClient.get(
      ApiEndpoints.storeRatings(storeId),
      queryParams: {
        'rating': ratingFilter,
        'page': page,
        'limit': limit,
      },
    );

    final store = StoreModel.fromJson(
      (response['store'] as Map<String, dynamic>?) ?? const {'id': 0},
    );
    final summary = RatingSummaryModel.fromJson(
      (response['summary'] as Map<String, dynamic>?) ?? const {},
    );
    final rawList = (response['data'] as List?) ?? const [];
    final ratings = rawList
        .whereType<Map<String, dynamic>>()
        .map(RatingModel.fromJson)
        .toList();
    final meta = PaginationMeta.fromJson(
      (response['meta'] as Map<String, dynamic>?) ?? const {},
    );

    return StoreRatingListResult(
      store: store,
      summary: summary,
      ratings: ratings,
      meta: meta,
    );
  }

  // #18 Kirim laporan kendala transaksi dari riwayat pesanan (foto bukti max 2 MB opsional)
  Future<ReportModel> submitStoreReport({
    required int orderId,
    required String reason,
    String? description,
    String? photoPath,
  }) async {
    if (!AppConstants.reportReasonLabels.containsKey(reason)) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Pilih alasan laporan yang valid.',
      );
    }

    final trimmedDescription = description?.trim() ?? '';
    if (reason == AppConstants.reportReasonOther && trimmedDescription.isEmpty) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Deskripsi wajib diisi jika memilih alasan lainnya.',
      );
    }

    final fields = <String, String>{'reason': reason};
    if (trimmedDescription.isNotEmpty) {
      fields['description'] = trimmedDescription;
    }

    Map<String, String>? filePaths;
    if (photoPath != null && photoPath.isNotEmpty) {
      final file = File(photoPath);
      if (!await file.exists()) {
        throw const ApiException(
          statusCode: 422,
          errorCode: 'VALIDATION_ERROR',
          message: 'File foto bukti tidak ditemukan di perangkat.',
        );
      }
      final sizeBytes = await file.length();
      if (sizeBytes > AppConstants.maxPhotoSizeBytes) {
        throw const ApiException(
          statusCode: 422,
          errorCode: 'VALIDATION_ERROR',
          message: 'Ukuran foto bukti melebihi batas maksimal 2 MB.',
        );
      }
      filePaths = {'photo': photoPath};
    }

    final response = await authRepository.runAuthenticated(
      (token) => apiClient.postMultipart(
        ApiEndpoints.orderReport(orderId),
        fields: fields,
        filePaths: filePaths,
        authToken: token,
      ),
    );

    return ReportModel.fromJson(response['data'] as Map<String, dynamic>);
  }
}
