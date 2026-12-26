/// Model satu baris barang yang tersimpan di dalam pesanan (snapshot saat checkout).
///
/// Server menyimpan salinan nama, harga, dan berat saat pesanan dibuat supaya
/// riwayat transaksi tidak ikut berubah meskipun penjual mengedit atau menghapus produk nanti.
/// Dipakai oleh endpoint: #11 (create order), #13 (buyer order detail), dan #20 (check pickup code).
class OrderItemModel {
  /// ID baris order_item di server.
  final int id;

  /// ID produk asli yang dibeli (dipakai juga saat tombol "Pesan Lagi" ditekan).
  final int productId;

  final String name;
  final String unit;
  final int quantity;

  /// Harga normal produk pada saat pesanan dibuat.
  final int originalPriceAtOrder;

  /// Harga diskon produk yang dibayar pada saat pesanan dibuat.
  final int priceAtOrder;

  /// Berat per unit (kg) pada saat pesanan dibuat.
  final double weightKgPerUnit;

  final String pickupStart;
  final String pickupDeadline;

  /// URL foto produk (boleh null jika produk tidak punya foto).
  final String? photoUrl;

  const OrderItemModel({
    required this.id,
    required this.productId,
    required this.name,
    required this.unit,
    required this.quantity,
    required this.originalPriceAtOrder,
    required this.priceAtOrder,
    required this.weightKgPerUnit,
    required this.pickupStart,
    required this.pickupDeadline,
    this.photoUrl,
  });

  /// Mengubah 1 objek di dalam array `"items"` JSON menjadi [OrderItemModel].
  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      id: (json['id'] as num).toInt(),
      productId: (json['product_id'] as num).toInt(),
      name: (json['name'] as String?) ?? '',
      unit: (json['unit'] as String?) ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      originalPriceAtOrder:
          (json['original_price_at_order'] as num?)?.toInt() ?? 0,
      priceAtOrder: (json['price_at_order'] as num?)?.toInt() ?? 0,
      weightKgPerUnit: (json['weight_kg_per_unit'] as num?)?.toDouble() ?? 0.0,
      pickupStart: (json['pickup_start'] as String?) ?? '',
      pickupDeadline: (json['pickup_deadline'] as String?) ?? '',
      photoUrl: json['photo_url'] as String?,
    );
  }

  /// Total harga untuk baris item ini (`priceAtOrder * quantity`).
  int get subtotal => priceAtOrder * quantity;
}
