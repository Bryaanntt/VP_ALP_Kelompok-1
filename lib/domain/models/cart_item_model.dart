import 'order_item_model.dart';
import 'product_model.dart';

// Data 1 item di keranjang lokal Flutter (tidak ada tabel keranjang di server).
class CartItemModel {
  final int productId;
  final String name;
  final String unit;
  final int originalPrice;
  final int discountPrice;
  final double weightKgPerUnit;
  final int? maxStock; // Batas stok saat tambah dari katalog (null kalau dari "Pesan Lagi")
  final String? photoUrl;
  final String pickupDeadline;
  final int quantity;

  const CartItemModel({
    required this.productId,
    required this.name,
    required this.unit,
    required this.originalPrice,
    required this.discountPrice,
    required this.weightKgPerUnit,
    this.maxStock,
    this.photoUrl,
    required this.pickupDeadline,
    required this.quantity,
  });

  // Ubah produk dari katalog jadi item keranjang
  factory CartItemModel.fromProduct(ProductModel product, {int quantity = 1}) {
    return CartItemModel(
      productId: product.id,
      name: product.name,
      unit: product.unit,
      originalPrice: product.originalPrice,
      discountPrice: product.discountPrice,
      weightKgPerUnit: product.weightKgPerUnit,
      maxStock: product.stock,
      photoUrl: product.photoUrl,
      pickupDeadline: product.pickupDeadline,
      quantity: quantity,
    );
  }

  // Ubah item riwayat pesanan jadi item keranjang (untuk tombol "Pesan Lagi")
  factory CartItemModel.fromOrderItem(OrderItemModel item) {
    return CartItemModel(
      productId: item.productId,
      name: item.name,
      unit: item.unit,
      originalPrice: item.originalPriceAtOrder,
      discountPrice: item.priceAtOrder,
      weightKgPerUnit: item.weightKgPerUnit,
      photoUrl: item.photoUrl,
      pickupDeadline: item.pickupDeadline,
      quantity: item.quantity,
    );
  }

  int get subtotal => discountPrice * quantity;
  int get totalSavings => (originalPrice - discountPrice) * quantity;
  double get totalWeightKg => weightKgPerUnit * quantity;

  CartItemModel copyWith({
    int? quantity,
    int? maxStock,
  }) {
    return CartItemModel(
      productId: productId,
      name: name,
      unit: unit,
      originalPrice: originalPrice,
      discountPrice: discountPrice,
      weightKgPerUnit: weightKgPerUnit,
      maxStock: maxStock ?? this.maxStock,
      photoUrl: photoUrl,
      pickupDeadline: pickupDeadline,
      quantity: quantity ?? this.quantity,
    );
  }

  // Format yang dikirim ke body items[] saat checkout POST /orders
  Map<String, dynamic> toOrderRequestJson() {
    return {
      'product_id': productId,
      'quantity': quantity,
    };
  }
}
