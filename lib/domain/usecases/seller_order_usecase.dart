import '../../core/constants/app_constants.dart';
import '../../core/errors/api_exception.dart';
import '../../data/repositories/seller_repository.dart';
import '../models/seller_order_model.dart';

// UseCase perantara SellerOrderViewModel <-> SellerRepository untuk pesanan & verifikasi lapak.
class SellerOrderUseCase {
  final SellerRepository sellerRepository;

  const SellerOrderUseCase({required this.sellerRepository});

  // Ambil daftar pesanan masuk / riwayat lapak + ringkasan omzet
  Future<SellerOrderListResult> getSellerOrders({
    String status = AppConstants.orderStatusReadyPickup,
    String period = 'week',
    String? search,
    int page = 1,
    int limit = 10,
  }) {
    return sellerRepository.getSellerOrders(
      status: status,
      period: period,
      search: search?.trim(),
      page: page,
      limit: limit,
    );
  }

  // Rapikan & validasi kode ambil PL-XXXX sebelum dicek ke server
  Future<SellerOrderModel> checkPickupCode(String orderCode) async {
    final normalizedCode = orderCode.trim().toUpperCase();
    if (normalizedCode.isEmpty) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Masukkan kode pesanan terlebih dahulu.',
      );
    }

    return sellerRepository.checkPickupCode(normalizedCode);
  }

  // Validasi kode ambil & metode bayar (tunai / qris_lapak) sebelum verifikasi lunas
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

    return sellerRepository.verifyAndCompleteOrder(
      orderCode: normalizedCode,
      paymentMethod: paymentMethod,
    );
  }
}

