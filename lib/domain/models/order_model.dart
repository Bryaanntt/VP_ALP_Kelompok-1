import '../../core/constants/app_constants.dart';
import 'order_item_model.dart';
import 'store_model.dart';

// Data pesanan di sisi Pembeli (untuk daftar pesanan, detail tiket PL-XXXX, & riwayat).
class OrderModel {
  final int id;
  final int storeId;
  final String? storeName; // Ada di daftar pesanan (#12)
  final String orderCode; // Kode tiket ambil, misal 'PL-7492'
  final String? thumbnailUrl; // Foto item pertama di kartu daftar (#12)
  final String? itemsSummary; // Ringkasan barang dari server (#12)
  final int totalPrice;
  final String status; // ready_pickup, completed, cancelled, atau expired
  final DateTime? sessionDeadlineAt; // Jam tutup sesi paling awal (#11 & #13)
  final DateTime pickupExpiresAt; // Batas waktu ambil sebelum hangus
  final bool isExtended;
  final bool canExtend;
  final bool hasRated;
  final int? userRating;
  final bool hasReported;
  final String? paymentMethod; // 'tunai' / 'qris_lapak' setelah lunas
  final DateTime? verifiedAt;
  final String? cancelledBy; // 'buyer' kalau dibatalkan pembeli
  final DateTime createdAt;
  final StoreModel? store; // Info lapak lengkap di halaman detail (#13)
  final List<OrderItemModel> items; // Daftar barang lengkap di #11 & #13

  const OrderModel({
    required this.id,
    required this.storeId,
    this.storeName,
    required this.orderCode,
    this.thumbnailUrl,
    this.itemsSummary,
    required this.totalPrice,
    required this.status,
    this.sessionDeadlineAt,
    required this.pickupExpiresAt,
    required this.isExtended,
    required this.canExtend,
    required this.hasRated,
    this.userRating,
    required this.hasReported,
    this.paymentMethod,
    this.verifiedAt,
    this.cancelledBy,
    required this.createdAt,
    this.store,
    this.items = const [],
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final parsedItems = rawItems is List
        ? rawItems
            .whereType<Map<String, dynamic>>()
            .map(OrderItemModel.fromJson)
            .toList()
        : <OrderItemModel>[];

    return OrderModel(
      id: (json['id'] as num).toInt(),
      storeId: (json['store_id'] as num).toInt(),
      storeName: json['store_name'] as String?,
      orderCode: (json['order_code'] as String?) ?? '',
      thumbnailUrl: json['thumbnail_url'] as String?,
      itemsSummary: json['items_summary'] as String?,
      totalPrice: (json['total_price'] as num?)?.toInt() ?? 0,
      status: (json['status'] as String?) ?? AppConstants.orderStatusReadyPickup,
      sessionDeadlineAt: _parseOptionalDate(json['session_deadline_at']),
      pickupExpiresAt: DateTime.parse(json['pickup_expires_at'] as String),
      isExtended: (json['is_extended'] as bool?) ?? false,
      canExtend: (json['can_extend'] as bool?) ?? false,
      hasRated: (json['has_rated'] as bool?) ?? false,
      userRating: (json['user_rating'] as num?)?.toInt(),
      hasReported: (json['has_reported'] as bool?) ?? false,
      paymentMethod: json['payment_method'] as String?,
      verifiedAt: _parseOptionalDate(json['verified_at']),
      cancelledBy: json['cancelled_by'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      store: json['store'] is Map<String, dynamic>
          ? StoreModel.fromJson(json['store'] as Map<String, dynamic>)
          : null,
      items: parsedItems,
    );
  }

  // Ambil nama lapak dari detail store kalau ada, kalau tidak pakai storeName dari list
  String get displayStoreName => store?.storeName ?? storeName ?? '';

  bool get isReadyPickup => status == AppConstants.orderStatusReadyPickup;
  bool get isCompleted => status == AppConstants.orderStatusCompleted;

  // Rating cuma boleh untuk pesanan selesai yang belum pernah dinilai
  bool get canRate => isCompleted && !hasRated;

  // Laporan cuma boleh untuk pesanan di Riwayat (bukan ready_pickup) & maksimal 1x
  bool get canReport => !isReadyPickup && !hasReported;

  // Perbarui sebagian field setelah extend, cancel, kirim rating, atau kirim laporan
  OrderModel copyWith({
    String? status,
    DateTime? pickupExpiresAt,
    bool? isExtended,
    bool? canExtend,
    bool? hasRated,
    int? userRating,
    bool? hasReported,
    String? cancelledBy,
  }) {
    return OrderModel(
      id: id,
      storeId: storeId,
      storeName: storeName,
      orderCode: orderCode,
      thumbnailUrl: thumbnailUrl,
      itemsSummary: itemsSummary,
      totalPrice: totalPrice,
      status: status ?? this.status,
      sessionDeadlineAt: sessionDeadlineAt,
      pickupExpiresAt: pickupExpiresAt ?? this.pickupExpiresAt,
      isExtended: isExtended ?? this.isExtended,
      canExtend: canExtend ?? this.canExtend,
      hasRated: hasRated ?? this.hasRated,
      userRating: userRating ?? this.userRating,
      hasReported: hasReported ?? this.hasReported,
      paymentMethod: paymentMethod,
      verifiedAt: verifiedAt,
      cancelledBy: cancelledBy ?? this.cancelledBy,
      createdAt: createdAt,
      store: store,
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
