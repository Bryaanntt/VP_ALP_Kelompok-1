// Data 1 baris barang di dalam pesanan (harga & berat dicatat saat checkout).
class OrderItemModel {
  final int id;
  final int productId;
  final String name;
  final String unit;
  final int quantity;
  final int originalPriceAtOrder;
  final int priceAtOrder;
  final double weightKgPerUnit;
  final String pickupStart;
  final String pickupDeadline;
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

  int get subtotal => priceAtOrder * quantity;
}
