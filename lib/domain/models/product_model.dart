import '../../core/constants/app_constants.dart';
import 'category_model.dart';
import 'store_model.dart';

// Data produk bahan pangan diskon yang tampil di katalog pembeli dan stok penjual.
class ProductModel {
  final int id;
  final String name;
  final String unit; // '250 gr', '500 gr', atau '1 kg'
  final int stock;
  final String stockUnitLabel;
  final double weightKgPerUnit;
  final int originalPrice;
  final int discountPrice;
  final int discountPercent;
  final String conditionNote; // Catatan kondisi barang, misal 'Bentuk kurang mulus'
  final String? description; // Opsional
  final String pickupStart;
  final String pickupDeadline;
  final String status; // 'available' atau 'sold_out'
  final String? photoUrl; // Foto utama (boleh null)
  final List<String> photoUrls; // Semua foto produk (maks 2)
  final List<CategoryModel> categories; // Bisa lebih dari 1 kategori
  final StoreModel? store; // Terisi di katalog/detail pembeli; null di endpoint penjual

  const ProductModel({
    required this.id,
    required this.name,
    required this.unit,
    required this.stock,
    required this.stockUnitLabel,
    required this.weightKgPerUnit,
    required this.originalPrice,
    required this.discountPrice,
    required this.discountPercent,
    required this.conditionNote,
    this.description,
    required this.pickupStart,
    required this.pickupDeadline,
    required this.status,
    this.photoUrl,
    required this.photoUrls,
    required this.categories,
    this.store,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final rawPhotoUrls = json['photo_urls'];
    final parsedPhotoUrls = rawPhotoUrls is List
        ? rawPhotoUrls.map((url) => url.toString()).toList()
        : <String>[];

    final rawCategories = json['categories'];
    final parsedCategories = rawCategories is List
        ? rawCategories
            .whereType<Map<String, dynamic>>()
            .map(CategoryModel.fromJson)
            .toList()
        : <CategoryModel>[];

    return ProductModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] as String?) ?? '',
      unit: (json['unit'] as String?) ?? '',
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      stockUnitLabel: (json['stock_unit_label'] as String?) ?? '',
      weightKgPerUnit: (json['weight_kg_per_unit'] as num?)?.toDouble() ?? 0.0,
      originalPrice: (json['original_price'] as num?)?.toInt() ?? 0,
      discountPrice: (json['discount_price'] as num?)?.toInt() ?? 0,
      discountPercent: (json['discount_percent'] as num?)?.toInt() ?? 0,
      conditionNote: (json['condition_note'] as String?) ?? '',
      description: json['description'] as String?,
      pickupStart: (json['pickup_start'] as String?) ?? '',
      pickupDeadline: (json['pickup_deadline'] as String?) ?? '',
      status: (json['status'] as String?) ?? AppConstants.productStatusSoldOut,
      photoUrl: json['photo_url'] as String?,
      photoUrls: parsedPhotoUrls,
      categories: parsedCategories,
      store: json['store'] is Map<String, dynamic>
          ? StoreModel.fromJson(json['store'] as Map<String, dynamic>)
          : null,
    );
  }

  // Produk bisa dibeli kalau status available dan stok > 0
  bool get isAvailable =>
      status == AppConstants.productStatusAvailable && stock > 0;

  // Selisih hemat per 1 unit
  int get savingsPerUnit => originalPrice - discountPrice;

  // Format jam sesi siap tampil, misal '08:00 - 15:00 WITA'
  String get pickupWindowText => '$pickupStart - $pickupDeadline WITA';
}
