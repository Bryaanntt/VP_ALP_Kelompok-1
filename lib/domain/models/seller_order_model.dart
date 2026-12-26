import '../../core/constants/app_constants.dart';
import 'order_item_model.dart';

/// Model ringkasan omzet & berat pangan terselamatkan untuk halaman Pesanan Penjual.
///
/// Berasal dari key `"summary"` di root JSON pada endpoint #19 (`GET /seller/orders`).
class SellerOrderSummary {
  /// Total pendapatan lapak dari transaksi selesai pada periode terpilih (Rupiah).
  final int totalRevenue;

  /// Jumlah pesanan selesai pada periode terpilih.
  final int completedCount;

  /// Total berat bahan pangan terselamatkan pada periode terpilih (kg).
  final double savedKg;

  /// Teks berat siap tampil dari server (contoh: `"18 kg"`).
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

/// Model pesanan masuk dan riwayat penjualan khusus di sisi Mitra Penjual.
///
/// Dipisahkan dari `OrderModel` (Pembeli) supaya field khusus penjual seperti
/// [buyerName] dan [buyerPhone] bersifat wajib (non-null) dan tidak menimbulkan dead field.
/// Dipakai oleh endpoint:
/// - #19 GET /seller/orders (daftar pesanan masuk / riwayat lapak)
/// - #20 GET /seller/orders/check/{order_code} (cek validitas kode PL-XXXX + detail item)
/// - #21 PATCH /seller/orders/{order_code}/verify (update lewat [copyWith] setelah lunas)
class SellerOrderModel {
  final int id;

  /// Kode pengambilan pesanan (format `PL-XXXX`).
  final String orderCode;

  /// Nama pembeli pemesan barang.
  final String buyerName;

  /// Nomor WhatsApp pembeli (format `628xxx`) untuk memudahkan komunikasi penjual.
  final String buyerPhone;

  /// Ringkasan daftar barang dalam pesanan (contoh: `"Tomat Merah Lokal · 1 kg (x2)"`).
  final String itemsSummary;

  /// Total uang yang harus diterima penjual dari pembeli (Rupiah).
  final int totalPrice;

  /// Status pesanan: `'ready_pickup'`, `'completed'`, `'cancelled'`, atau `'expired'`.
  final String status;

  /// Aturan UI dari API Spec (#20 hal. 33):
  /// Jika [isExtended] == true, UI Penjual WAJIB menampilkan badge `'Di jalan (+45 mnt)'`.
  final bool isExtended;

  /// Batas waktu pengambilan pesanan sebelum hangus.
  final DateTime pickupExpiresAt;

  /// Metode bayar setelah diverifikasi (`'tunai'` / `'qris_lapak'`, null jika belum lunas).
  final String? paymentMethod;

  /// Waktu verifikasi lunas (null jika belum lunas).
  final DateTime? verifiedAt;

  /// Pihak pembatal (`'buyer'` jika dibatalkan pembeli, selain itu null).
  final String? cancelledBy;

  /// Waktu pesanan dibuat (tersedia di #19; bisa null pada response #20).
  final DateTime? createdAt;

  /// Rincian barang lengkap (terisi pada #20 saat cek kode ambil; kosong pada #19).
  final List<OrderItemModel> items;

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

  /// Mengubah JSON pesanan sisi Penjual (#19, #20) menjadi objek [SellerOrderModel].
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

  /// True jika pesanan masih menunggu pembeli datang mengambil dan membayar di lapak.
  bool get isReadyPickup => status == AppConstants.orderStatusReadyPickup;

  /// Membuat salinan baru setelah penjual mengonfirmasi pembayaran lunas (#21 verify).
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
