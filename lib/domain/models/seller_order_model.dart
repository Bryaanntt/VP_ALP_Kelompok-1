import '../../core/constants/app_constants.dart';
import 'order_item_model.dart';

// Ringkasan omzet dan total berat diselamatkan di halaman Pesanan Penjual (#19).
class SellerOrderSummary {
  final int totalRevenue;
  final int completedCount;
  final double savedKg;
  final String savedDisplay;

  const SellerOrderSummary({
    required this.totalRevenue,
    required this.completedCount,
    required this.savedKg,
    required this.savedDisplay,
  });

  factory SellerOrderSummary.fromJson(Map<String, dynamic> json) {
    return SellerOrderSummary(
      totalRevenue: (json['total_revenue'] as num?)?.toInt() ?? 0,
      completedCount: (json['completed_count'] as num?)?.toInt() ?? 0,
      savedKg: (json['saved_kg'] as num?)?.toDouble() ?? 0.0,
      savedDisplay: (json['saved_display'] as String?) ?? '0 gr',
    );
  }
}

// Data pesanan di sisi Penjual (daftar pesanan masuk #19 & hasil cek kode PL-XXXX #20).
class SellerOrderModel {
  final int id;
  final String orderCode;
  final String buyerName;
  final String buyerPhone;
  final String itemsSummary;
  final int totalPrice;
  final String status;
  final bool isExtended; // Kalau true, tampilkan badge 'Di jalan (+45 mnt)'
  final DateTime pickupExpiresAt;
  final String? paymentMethod;
  final DateTime? verifiedAt;
  final String? cancelledBy;
  final DateTime? createdAt;
  final List<OrderItemModel> items; // Terisi saat cek kode ambil (#20)

  const SellerOrderModel({
    required this.id,
    required this.orderCode,
    required this.buyerName,
    required this.buyerPhone,
    required this.itemsSummary,
    required this.totalPrice,
    required this.status,
    required this.isExtended,
    required this.pickupExpiresAt,
    this.paymentMethod,
    this.verifiedAt,
    this.cancelledBy,
    this.createdAt,
    this.items = const [],
  });

  factory SellerOrderModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final parsedItems = rawItems is List
        ? rawItems
            .whereType<Map<String, dynamic>>()
            .map(OrderItemModel.fromJson)
            .toList()
        : <OrderItemModel>[];

    return SellerOrderModel(
      id: (json['id'] as num).toInt(),
      orderCode: (json['order_code'] as String?) ?? '',
      buyerName: (json['buyer_name'] as String?) ?? '',
      buyerPhone: (json['buyer_phone'] as String?) ?? '',
      itemsSummary: (json['items_summary'] as String?) ?? '',
      totalPrice: (json['total_price'] as num?)?.toInt() ?? 0,
      status: (json['status'] as String?) ?? AppConstants.orderStatusReadyPickup,
      isExtended: (json['is_extended'] as bool?) ?? false,
      pickupExpiresAt: DateTime.parse(json['pickup_expires_at'] as String),
      paymentMethod: json['payment_method'] as String?,
      verifiedAt: _parseOptionalDate(json['verified_at']),
      cancelledBy: json['cancelled_by'] as String?,
      createdAt: _parseOptionalDate(json['created_at']),
      items: parsedItems,
    );
  }

  bool get isReadyPickup => status == AppConstants.orderStatusReadyPickup;

  // Update status dan metode bayar setelah penjual klik verifikasi lunas (#21)
  SellerOrderModel copyWith({
    String? status,
    String? paymentMethod,
    DateTime? verifiedAt,
  }) {
    return SellerOrderModel(
      id: id,
      orderCode: orderCode,
      buyerName: buyerName,
      buyerPhone: buyerPhone,
      itemsSummary: itemsSummary,
      totalPrice: totalPrice,
      status: status ?? this.status,
      isExtended: isExtended,
      pickupExpiresAt: pickupExpiresAt,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      cancelledBy: cancelledBy,
      createdAt: createdAt,
      items: items,
    );
  }

  static DateTime? _parseOptionalDate(dynamic value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}
