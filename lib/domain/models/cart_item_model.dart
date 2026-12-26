import 'order_item_model.dart';
import 'product_model.dart';

/// Model satu barang di dalam Keranjang Belanja Lokal Flutter (Client-Side Cart).
///
/// Sesuai API Spec (Glossary hal. 42), server tidak menyimpan tabel `carts`.
/// Keranjang dikelola di sisi Flutter (di `CartViewModel`) untuk 1 lapak sekaligus,
/// lalu saat checkout diubah menjadi JSON `{"product_id": ..., "quantity": ...}`
/// untuk dikirim ke endpoint #11 (`POST /orders`).
class CartItemModel {
  final int productId;
  final String name;
  final String unit;
  final int originalPrice;
  final int discountPrice;
  final double weightKgPerUnit;

  /// Batas stok maksimal produk saat diambil dari katalog agar jumlah tidak melebihi stok.
  /// Bernilai null jika item dimuat ulang dari tombol "Pesan Lagi" (riwayat order #13).
  final int? maxStock;

  final String? photoUrl;
  final String pickupDeadline;

  /// Jumlah unit yang dimasukkan pembeli ke keranjang (minimal 1).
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

  /// Membuat item keranjang langsung dari [ProductModel] yang dipilih di katalog/detail.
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

  /// Membuat item keranjang dari [OrderItemModel] untuk fitur "Pesan Lagi" (dari #13).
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

  /// Total harga diskon item ini (`discountPrice * quantity`).
  int get subtotal => discountPrice * quantity;

  /// Total uang yang dihemat pembeli dari item ini dibanding harga normal.
  int get totalSavings => (originalPrice - discountPrice) * quantity;

  /// Total berat bahan pangan yang diselamatkan dari item ini (kg).
  double get totalWeightKg => weightKgPerUnit * quantity;

  /// Membuat salinan item keranjang dengan jumlah (`quantity`) baru tanpa merusak objek lama.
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

  /// Mengubah item ini menjadi format body `items[]` yang diminta endpoint #11 (`POST /orders`).
  Map<String, dynamic> toOrderRequestJson() {
    return {
      'product_id': productId,
      'quantity': quantity,
    };
  }
}
