import '../../core/constants/app_constants.dart';
import 'order_item_model.dart';
import 'store_model.dart';

/// Model pesanan di sisi Pembeli.
///
/// Dipakai oleh endpoint:
/// - #11 POST /orders (response pesanan baru setelah checkout)
/// - #12 GET /orders (daftar pesanan aktif & riwayat)
/// - #13 GET /orders/{id} (detail tiket pengambilan PL-XXXX + info lapak + daftar item)
/// - #14 PATCH /orders/{id}/extend & #15 PATCH /orders/{id}/cancel (update lewat [copyWith])
class OrderModel {
  final int id;
  final int storeId;

  /// Nama lapak singkat (dikirim pada daftar pesanan #12; di #13 nama lapak ada di dalam [store]).
  final String? storeName;

  /// Kode tiket unik untuk ditunjukkan ke penjual saat ambil barang (format `PL-XXXX`).
  final String orderCode;

  /// Foto thumbnail item pertama pada kartu daftar pesanan (#12, boleh null).
  final String? thumbnailUrl;

  /// Teks ringkasan item pada kartu daftar pesanan (#12), contoh: `"Wortel Lokal · 500 gr (x2)"`.
  final String? itemsSummary;

  /// Total tagihan yang dibayar pembeli langsung di lapak (Rupiah).
  final int totalPrice;

  /// Status pesanan: `'ready_pickup'`, `'completed'`, `'cancelled'`, atau `'expired'`.
  final String status;

  /// Jam tutup sesi paling awal dari semua item dalam pesanan (dikirim di #11 & #13).
  final DateTime? sessionDeadlineAt;

  /// Batas waktu pengambilan sebelum pesanan otomatis hangus (expired).
  final DateTime pickupExpiresAt;

  /// True jika pembeli sudah pernah menggunakan perpanjangan waktu +45 menit.
  final bool isExtended;

  /// True jika menurut server tombol perpanjangan +45 menit sedang boleh ditekan.
  final bool canExtend;

  /// True jika pembeli sudah memberi rating untuk pesanan ini.
  final bool hasRated;

  /// Angka bintang 1-5 yang diberikan pembeli (null jika belum menilai).
  final int? userRating;

  /// True jika pembeli sudah mengirim laporan kendala untuk pesanan ini.
  final bool hasReported;

  /// Metode bayar saat selesai (`'tunai'` / `'qris_lapak'`, null jika belum diverifikasi).
  final String? paymentMethod;

  /// Waktu pesanan dikonfirmasi lunas oleh penjual (null jika belum selesai).
  final DateTime? verifiedAt;

  /// Pihak yang membatalkan (`'buyer'` hanya jika status = `'cancelled'`, selain itu null).
  final String? cancelledBy;

  /// Waktu pesanan pertama kali dibuat.
  final DateTime createdAt;

  /// Detail lengkap profil lapak (dikirim di #13 agar pembeli bisa buka WA / Google Maps lapak).
  final StoreModel? store;

  /// Daftar detail item yang dipesan (terisi di #11 & #13; list kosong di #12).
  final List<OrderItemModel> items;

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

  /// Mengubah JSON pesanan sisi Pembeli (#11, #12, #13) menjadi objek [OrderModel].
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

  /// Nama lapak siap tampil (otomatis ambil dari [store] jika ada, atau fallback ke [storeName]).
  String get displayStoreName => store?.storeName ?? storeName ?? '';

  /// True jika pesanan masih aktif menunggu diambil pembeli.
  bool get isReadyPickup => status == AppConstants.orderStatusReadyPickup;

  /// True jika pesanan sudah selesai & lunas.
  bool get isCompleted => status == AppConstants.orderStatusCompleted;

  /// True jika tombol "Beri Rating" boleh ditampilkan (hanya pesanan selesai & belum dinilai).
  bool get canRate => isCompleted && !hasRated;

  /// True jika tombol "Laporkan" boleh ditampilkan (hanya pesanan di Riwayat & belum pernah dilaporkan).
  bool get canReport => !isReadyPickup && !hasReported;

  /// Membuat salinan baru [OrderModel] setelah aksi perpanjang (#14), batal (#15),
  /// kirim rating (#16), atau kirim laporan (#18) berhasil.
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
