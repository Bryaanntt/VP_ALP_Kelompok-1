import '../../core/constants/app_constants.dart';
import 'category_model.dart';
import 'store_model.dart';

/// Model produk bahan pangan segar yang dijual murah sebelum melewati batas layak jual.
///
/// Dipakai oleh sisi Pembeli (#7 katalog, #8 detail produk) dan sisi Penjual
/// (#9 tambah produk, #10 ubah produk, #22 daftar stok di dasbor).
/// Catatan null-safety sesuai API Spec hal. 43:
/// - [photoUrl] bisa null (misal data awal/seeder tanpa foto).
/// - [description] opsional sehingga bisa null.
/// - [store] bernilai null pada endpoint penjual (#9, #10, #22) karena penjual sudah tahu lapaknya sendiri.
/// - [photoUrls] selalu berupa List (bisa kosong, tidak pernah null).
class ProductModel {
  final int id;
  final String name;

  /// Satuan berat baku: `'250 gr'`, `'500 gr'`, atau `'1 kg'`.
  final String unit;

  /// Sisa jumlah stok yang masih tersedia.
  final int stock;

  /// Label satuan stok dari server (contoh: `'kg'`).
  final String stockUnitLabel;

  /// Berat 1 unit produk dalam kilogram (0.25 / 0.5 / 1.0).
  final double weightKgPerUnit;

  /// Harga normal pasar sebelum didiskon (dalam Rupiah).
  final int originalPrice;

  /// Harga murah setelah didiskon yang dibayar pembeli (dalam Rupiah).
  final int discountPrice;

  /// Persentase diskon yang sudah dihitung server (contoh: `46` berarti diskon 46%).
  final int discountPercent;

  /// Catatan singkat kondisi fisik bahan (contoh: `"Bentuk kurang mulus"`).
  final String conditionNote;

  /// Deskripsi lengkap tambahan (opsional / boleh null).
  final String? description;

  /// Jam mulai sesi pengambilan format `"HH:mm"` (contoh: `"08:00"`).
  final String pickupStart;

  /// Jam tutup sesi pengambilan format `"HH:mm"` (contoh: `"15:00"`).
  final String pickupDeadline;

  /// Status ketersediaan produk: `'available'` atau `'sold_out'`.
  final String status;

  /// URL foto utama produk (boleh null).
  final String? photoUrl;

  /// Semua URL foto produk (maks. 2 foto, selalu berbentuk List).
  final List<String> photoUrls;

  /// Daftar kategori milik produk ini (1 produk bisa punya lebih dari 1 kategori / M:N).
  final List<CategoryModel> categories;

  /// Profil lapak penjual (terisi di #7 & #8; null di #9, #10, #22).
  final StoreModel? store;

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

  /// Mengubah JSON produk dari server menjadi objek [ProductModel].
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

  /// True jika produk masih aktif dan stoknya masih tersedia untuk dibeli.
  bool get isAvailable =>
      status == AppConstants.productStatusAvailable && stock > 0;

  /// Selisih uang yang dihemat pembeli untuk 1 unit produk ini.
  int get savingsPerUnit => originalPrice - discountPrice;

  /// Teks jam sesi pengambilan yang siap ditampilkan di UI (contoh: `"08:00 - 15:00 WITA"`).
  String get pickupWindowText => '$pickupStart - $pickupDeadline WITA';
}
