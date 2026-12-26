/// Model kategori bahan pangan baku PanganLestari.
///
/// Server menyediakan 5 kategori tetap pada endpoint #6 (`GET /categories`):
/// 1. Tomat & Cabai
/// 2. Sayur Daun
/// 3. Umbi & Bumbu
/// 4. Buah
/// 5. Paket Hemat
class CategoryModel {
  final int id;

  /// Nama kategori yang ditampilkan di UI (contoh: `"Tomat & Cabai"`).
  final String name;

  /// Versi huruf kecil tanpa spasi untuk identifikasi (contoh: `"tomat-cabai"`).
  final String slug;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
  });

  /// Mengubah JSON kategori dari server menjadi objek [CategoryModel].
  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] as String?) ?? '',
      slug: (json['slug'] as String?) ?? '',
    );
  }
}
