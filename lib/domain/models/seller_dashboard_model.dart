import 'product_model.dart';
import 'store_model.dart';

// Angka ringkasan KPI di bagian atas Dasbor Penjual (#22).
class SellerDashboardSummary {
  final int pendingPickups; // Pesanan yang menunggu diambil pembeli
  final double savedKgThisWeek;
  final String savedDisplayThisWeek;
  final int activeProducts; // Produk yang masih available

  const SellerDashboardSummary({
    required this.pendingPickups,
    required this.savedKgThisWeek,
    required this.savedDisplayThisWeek,
    required this.activeProducts,
  });

  factory SellerDashboardSummary.fromJson(Map<String, dynamic> json) {
    return SellerDashboardSummary(
      pendingPickups: (json['pending_pickups'] as num?)?.toInt() ?? 0,
      savedKgThisWeek: (json['saved_kg_this_week'] as num?)?.toDouble() ?? 0.0,
      savedDisplayThisWeek:
          (json['saved_display_this_week'] as String?) ?? '0 gr',
      activeProducts: (json['active_products'] as num?)?.toInt() ?? 0,
    );
  }
}

// Gabungan profil lapak, KPI, dan daftar stok produk di halaman Dasbor Penjual (#22).
class SellerDashboardModel {
  final StoreModel store;
  final SellerDashboardSummary summary;
  final List<ProductModel> products;

  const SellerDashboardModel({
    required this.store,
    required this.summary,
    required this.products,
  });

  factory SellerDashboardModel.fromJson(Map<String, dynamic> json) {
    final rawProducts = json['products'];
    final parsedProducts = rawProducts is List
        ? rawProducts
            .whereType<Map<String, dynamic>>()
            .map(ProductModel.fromJson)
            .toList()
        : <ProductModel>[];

    return SellerDashboardModel(
      store: StoreModel.fromJson(json['store'] as Map<String, dynamic>),
      summary: SellerDashboardSummary.fromJson(
        json['summary'] as Map<String, dynamic>,
      ),
      products: parsedProducts,
    );
  }
}
