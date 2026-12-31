import '../../core/constants/api_endpoints.dart';
import '../../domain/models/category_model.dart';
import '../../domain/models/pagination_meta.dart';
import '../../domain/models/product_model.dart';
import '../services/api_client.dart';
import 'auth_repository.dart';

// Gabungan hasil daftar produk + info halamannya (pagination).
class ProductListResult {
  final List<ProductModel> products;
  final PaginationMeta meta;

  const ProductListResult({
    required this.products,
    required this.meta,
  });
}

// Repository murni untuk data kategori (SSOT cache), katalog (#6-#8), dan produk penjual (#9, #10, #25).
// Validasi harga, stok, satuan, dan foto <= 2 MB dilakukan di SellerDashboardUseCase.
class ProductRepository {
  final ApiClient apiClient;
  final AuthRepository authRepository;

  // Simpan 5 kategori di memori setelah diambil pertama kali biar tidak panggil API terus-terusan
  List<CategoryModel> _cachedCategories = const [];

  ProductRepository({
    required this.apiClient,
    required this.authRepository,
  });

  // Baca cache kategori langsung (SSOT untuk CatalogViewModel & SellerDashboardViewModel)
  List<CategoryModel> get cachedCategories => _cachedCategories;

  // #6 Ambil 5 kategori bahan pangan (pakai cache kalau sudah pernah dimuat)
  Future<List<CategoryModel>> getCategories() async {
    if (_cachedCategories.isNotEmpty) {
      return _cachedCategories;
    }

    final response = await apiClient.get(ApiEndpoints.categories);
    final rawList = (response['data'] as List?) ?? const [];
    final categories = rawList
        .whereType<Map<String, dynamic>>()
        .map(CategoryModel.fromJson)
        .toList();

    _cachedCategories = List.unmodifiable(categories);
    return _cachedCategories;
  }

  // #7 Ambil katalog produk dengan search, filter, sort, dan halaman
  Future<ProductListResult> getProducts({
    String? search,
    String? district,
    int? categoryId,
    int? storeId,
    bool availableNow = false,
    String sort = 'newest',
    int page = 1,
    int limit = 10,
  }) async {
    final queryParams = <String, dynamic>{
      'search': search?.trim(),
      'district': district,
      'category_id': categoryId,
      'store_id': storeId,
      'available_now': availableNow ? 'true' : 'false',
      'sort': sort,
      'page': page,
      'limit': limit,
    };

    final response = await apiClient.get(
      ApiEndpoints.products,
      queryParams: queryParams,
    );

    final rawList = (response['data'] as List?) ?? const [];
    final products = rawList
        .whereType<Map<String, dynamic>>()
        .map(ProductModel.fromJson)
        .toList();

    final meta = PaginationMeta.fromJson(
      (response['meta'] as Map<String, dynamic>?) ?? const {},
    );

    return ProductListResult(products: products, meta: meta);
  }

  // #8 Ambil detail lengkap 1 produk
  Future<ProductModel> getProductDetail(int productId) async {
    final response = await apiClient.get(
      ApiEndpoints.productDetail(productId),
    );
    return ProductModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  // #9 Penjual tambah stok produk baru (kirim multipart beserta file foto)
  Future<ProductModel> createProduct({
    required String name,
    required List<int> categoryIds,
    required String unit,
    required String conditionNote,
    String? description,
    required int originalPrice,
    required int discountPrice,
    required int stock,
    required String pickupStart,
    required String pickupDeadline,
    required String photoPath,
    String? photo2Path,
  }) async {
    final fields = <String, String>{
      'name': name,
      'unit': unit,
      'condition_note': conditionNote,
      'original_price': originalPrice.toString(),
      'discount_price': discountPrice.toString(),
      'stock': stock.toString(),
      'pickup_start': pickupStart,
      'pickup_deadline': pickupDeadline,
    };

    if (description != null) {
      fields['description'] = description;
    }

    final filePaths = <String, String>{'photo': photoPath};
    if (photo2Path != null) {
      filePaths['photo_2'] = photo2Path;
    }

    final response = await authRepository.runAuthenticated(
      (token) => apiClient.postMultipart(
        ApiEndpoints.sellerProducts,
        fields: fields,
        listFields: {
          'category_ids': categoryIds.map((id) => id.toString()).toList(),
        },
        filePaths: filePaths,
        authToken: token,
      ),
    );

    return ProductModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  // #10 Penjual edit produk (kalau ganti foto pakai POST + _method=PATCH, kalau tidak cukup PATCH JSON)
  Future<ProductModel> updateProduct({
    required int productId,
    String? name,
    List<int>? categoryIds,
    String? unit,
    String? conditionNote,
    String? description,
    int? originalPrice,
    int? discountPrice,
    int? stock,
    String? status,
    String? pickupStart,
    String? pickupDeadline,
    String? photoPath,
    String? photo2Path,
    bool removePhoto2 = false,
  }) async {
    final hasPhotoChange =
        (photoPath != null && photoPath.isNotEmpty) ||
        (photo2Path != null && photo2Path.isNotEmpty) ||
        removePhoto2;

    if (hasPhotoChange) {
      final fields = <String, String>{'_method': 'PATCH'};
      if (name != null) fields['name'] = name;
      if (unit != null) fields['unit'] = unit;
      if (conditionNote != null) fields['condition_note'] = conditionNote;
      if (description != null) fields['description'] = description;
      if (originalPrice != null) {
        fields['original_price'] = originalPrice.toString();
      }
      if (discountPrice != null) {
        fields['discount_price'] = discountPrice.toString();
      }
      if (stock != null) fields['stock'] = stock.toString();
      if (status != null) fields['status'] = status;
      if (pickupStart != null) fields['pickup_start'] = pickupStart;
      if (pickupDeadline != null) fields['pickup_deadline'] = pickupDeadline;
      if (removePhoto2) fields['remove_photo_2'] = 'true';

      final filePaths = <String, String>{};
      if (photoPath != null && photoPath.isNotEmpty) {
        filePaths['photo'] = photoPath;
      }
      if (photo2Path != null && photo2Path.isNotEmpty) {
        filePaths['photo_2'] = photo2Path;
      }

      final response = await authRepository.runAuthenticated(
        (token) => apiClient.postMultipart(
          ApiEndpoints.sellerProductById(productId),
          fields: fields,
          listFields: categoryIds != null
              ? {'category_ids': categoryIds.map((id) => id.toString()).toList()}
              : null,
          filePaths: filePaths.isEmpty ? null : filePaths,
          authToken: token,
        ),
      );
      return ProductModel.fromJson(response['data'] as Map<String, dynamic>);
    }

    // Tanpa perubahan foto, cukup kirim PATCH JSON biasa
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (categoryIds != null) body['category_ids'] = categoryIds;
    if (unit != null) body['unit'] = unit;
    if (conditionNote != null) body['condition_note'] = conditionNote;
    if (description != null) body['description'] = description;
    if (originalPrice != null) body['original_price'] = originalPrice;
    if (discountPrice != null) body['discount_price'] = discountPrice;
    if (stock != null) body['stock'] = stock;
    if (status != null) body['status'] = status;
    if (pickupStart != null) body['pickup_start'] = pickupStart;
    if (pickupDeadline != null) body['pickup_deadline'] = pickupDeadline;

    final response = await authRepository.runAuthenticated(
      (token) => apiClient.patch(
        ApiEndpoints.sellerProductById(productId),
        body: body,
        authToken: token,
      ),
    );
    return ProductModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  // #25 Penjual hapus produk (soft delete)
  Future<void> deleteProduct(int productId) async {
    await authRepository.runAuthenticated(
      (token) => apiClient.delete(
        ApiEndpoints.sellerProductById(productId),
        authToken: token,
      ),
    );
  }
}
