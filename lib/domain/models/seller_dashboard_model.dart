import 'product_model.dart';
import 'store_model.dart';

/// Model angka KPI ringkas pada halaman Dasbor Mitra Penjual (#22).
class SellerDashboardSummary {
  /// Jumlah pesanan aktif (`ready_pickup`) yang menunggu diambil pembeli.
  final int pendingPickups;

  /// Total berat bahan yang berhasil diselamatkan minggu ini (dalam kg).
  final double savedKgThisWeek;

  /// Teks berat minggu ini siap tampil dari server (contoh: `"18 kg"`).
  final String savedDisplayThisWeek;

  /// Jumlah produk di lapak ini yang masih aktif (`available`).
  final int activeProducts;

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

/// Model gabungan halaman Dasbor & Tab Stok Lapak Penjual (#22 `GET /seller/dashboard`).
///
/// Server menggabungkan profil lapak, angka KPI, dan daftar stok produk dalam 1 request
/// supaya halaman Dasbor Penjual cukup memanggil 1 API saja (lebih hemat & cepat).
class SellerDashboardModel {
  /// Profil lengkap lapak penjual (termasuk status buka/tutup `isOpen`).
  final StoreModel store;

  /// Ringkasan angka KPI dasbor penjual.
  final SellerDashboardSummary summary;

  /// Daftar seluruh stok bahan baku milik lapak ini.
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
