import '../../core/constants/app_constants.dart';
import '../../core/errors/api_exception.dart';
import '../../core/utils/validators.dart';
import '../../data/repositories/buyer_order_repository.dart';
import '../models/cart_item_model.dart';
import '../models/order_model.dart';
import '../models/rating_model.dart';
import '../models/report_model.dart';

// UseCase perantara CartViewModel & BuyerOrderViewModel <-> BuyerOrderRepository.
// Semua aturan validasi checkout, rating, dan laporan kendala Pembeli ada di sini.
class BuyerOrderUseCase {
  final BuyerOrderRepository buyerOrderRepository;

  const BuyerOrderUseCase({required this.buyerOrderRepository});

  // Validasi isi keranjang sebelum checkout ke server
  Future<OrderModel> checkoutOrder({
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

    return buyerOrderRepository.createOrder(
      storeId: storeId,
      items: items,
    );
  }

  // Ambil daftar pesanan Pembeli (aktif / riwayat) + ringkasan impact
  Future<BuyerOrderListResult> getBuyerOrders({
    String status = 'active',
    String filter = 'all',
    int page = 1,
    int limit = 10,
  }) {
    return buyerOrderRepository.getBuyerOrders(
      status: status,
      filter: filter,
      page: page,
      limit: limit,
    );
  }

  // Ambil detail tiket 1 pesanan
  Future<OrderModel> getBuyerOrderDetail(int orderId) {
    return buyerOrderRepository.getBuyerOrderDetail(orderId);
  }

  // Perpanjang batas waktu ambil +45 menit
  Future<ExtendOrderResult> extendOrder(int orderId) {
    return buyerOrderRepository.extendOrder(orderId);
  }

  // Batalkan pesanan aktif
  Future<void> cancelOrder(int orderId) {
    return buyerOrderRepository.cancelOrder(orderId);
  }

  // Validasi bintang 1-5 sebelum kirim rating lapak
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

    final trimmedComment = comment?.trim();
    return buyerOrderRepository.submitStoreRating(
      orderId: orderId,
      rating: rating,
      tags: tags,
      comment: (trimmedComment != null && trimmedComment.isNotEmpty)
          ? trimmedComment
          : null,
    );
  }

  // Ambil ulasan publik & statistik bintang 1 lapak
  Future<StoreRatingListResult> getStoreRatings({
    required int storeId,
    String ratingFilter = 'all',
    int page = 1,
    int limit = 10,
  }) {
    return buyerOrderRepository.getStoreRatings(
      storeId: storeId,
      ratingFilter: ratingFilter,
      page: page,
      limit: limit,
    );
  }

  // Validasi alasan laporan, deskripsi wajib untuk 'lainnya', & foto bukti max 2 MB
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
    if (reason == AppConstants.reportReasonOther &&
        trimmedDescription.isEmpty) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Deskripsi wajib diisi jika memilih alasan lainnya.',
      );
    }

    String? validatedPhotoPath;
    if (photoPath != null && photoPath.isNotEmpty) {
      await AppValidators.validatePhotoFile(
        photoPath,
        fieldLabel: 'foto bukti',
      );
      validatedPhotoPath = photoPath;
    }

    return buyerOrderRepository.submitStoreReport(
      orderId: orderId,
      reason: reason,
      description: trimmedDescription.isNotEmpty ? trimmedDescription : null,
      photoPath: validatedPhotoPath,
    );
  }
}

