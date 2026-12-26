import 'dart:io';

import '../../core/config/app_config.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/api_exception.dart';
import '../../domain/models/category_model.dart';
import '../../domain/models/pagination_meta.dart';
import '../../domain/models/product_model.dart';
import '../services/api_client.dart';
import 'auth_repository.dart';

/// Wadah hasil daftar produk katalog beserta informasi halaman (paginasi).
class ProductListResult {
  final List<ProductModel> products;
  final PaginationMeta meta;

  const ProductListResult({
    required this.products,
    required this.meta,
  });
}

/// Repository katalog, kategori, dan manajemen stok produk (SSOT Produk & Kategori).
///
/// Mencakup 6 endpoint:
/// - Publik (Pembeli & Penjual): #6 list categories, #7 list products, #8 get product detail
/// - Terproteksi (Khusus Penjual): #9 create product, #10 update product, #25 delete product
class ProductRepository {
  final ApiClient apiClient;
  final AuthRepository authRepository;

  /// Cache 5 kategori baku agar tidak memanggil API berulang kali tiap pindah halaman.
  List<CategoryModel> _cachedCategories = const [];

  ProductRepository({
    required this.apiClient,
    required this.authRepository,
  });

  /// #6 Mengambil daftar 5 kategori bahan pangan (memakai cache SSOT jika sudah pernah dimuat).
  Future<List<CategoryModel>> getCategories({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedCategories.isNotEmpty) {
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

  /// #7 Mengambil katalog produk tersedia dengan dukungan pencarian, filter, sorting, & halaman.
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

  /// #8 Mengambil detail lengkap 1 produk beserta kategori, daftar foto, dan profil lapak.
  Future<ProductModel> getProductDetail(int productId) async {
    final response = await apiClient.get(
      ApiEndpoints.productDetail(productId),
    );
    return ProductModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// #9 Mitra Penjual menambahkan stok bahan baku baru (wajib 1 foto, opsional foto ke-2).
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
    // Pengecekan aturan data sebelum dikirim ke server.
    if (name.trim().isEmpty || conditionNote.trim().isEmpty) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Nama produk dan catatan kondisi wajib diisi.',
      );
    }
    if (categoryIds.isEmpty) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Pilih minimal 1 kategori produk.',
      );
    }
    if (!AppConstants.productUnits.contains(unit)) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Satuan berat harus 250 gr, 500 gr, atau 1 kg.',
      );
    }
    if (originalPrice < 1000) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Harga normal minimal Rp 1.000.',
      );
    }
    if (discountPrice < 500 || discountPrice >= originalPrice) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Harga diskon minimal Rp 500 dan harus lebih murah dari harga normal.',
      );
    }
    if (stock < 1) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Stok awal minimal 1.',
      );
    }

    await _validatePhotoFile(photoPath, fieldLabel: 'foto utama');
    if (photo2Path != null && photo2Path.isNotEmpty) {
      await _validatePhotoFile(photo2Path, fieldLabel: 'foto kedua');
    }

    final fields = <String, String>{
      'name': name.trim(),
      'unit': unit,
      'condition_note': conditionNote.trim(),
      'original_price': originalPrice.toString(),
      'discount_price': discountPrice.toString(),
      'stock': stock.toString(),
      'pickup_start': pickupStart.trim(),
      'pickup_deadline': pickupDeadline.trim(),
    };

    if (description != null && description.trim().isNotEmpty) {
      fields['description'] = description.trim();
    }

    final filePaths = <String, String>{'photo': photoPath};
    if (photo2Path != null && photo2Path.isNotEmpty) {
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

  /// #10 Mitra Penjual memperbarui data produk (stok, harga, kategori, jam sesi, status, atau foto).
  ///
  /// Jika ada penggantian/penghapusan foto, request otomatis memakai multipart `POST` dengan
  /// field `_method=PATCH`. Jika tidak ada perubahan foto, cukup memakai `PATCH` JSON biasa.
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
    // Pengecekan konsistensi stok, harga, dan satuan sebelum dikirim.
    if (unit != null && !AppConstants.productUnits.contains(unit)) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Satuan berat harus 250 gr, 500 gr, atau 1 kg.',
      );
    }
    if (stock != null && stock < 0) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Stok tidak boleh kurang dari 0.',
      );
    }
    if (stock == 0 && status == AppConstants.productStatusAvailable) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Produk dengan stok 0 tidak dapat berstatus tersedia.',
      );
    }
    if (originalPrice != null &&
        discountPrice != null &&
        discountPrice >= originalPrice) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Harga diskon harus lebih kecil dari harga normal.',
      );
    }

    final hasPhotoChange =
        (photoPath != null && photoPath.isNotEmpty) ||
        (photo2Path != null && photo2Path.isNotEmpty) ||
        removePhoto2;

    if (hasPhotoChange) {
      if (photoPath != null && photoPath.isNotEmpty) {
        await _validatePhotoFile(photoPath, fieldLabel: 'foto utama');
      }
      if (photo2Path != null && photo2Path.isNotEmpty) {
        await _validatePhotoFile(photo2Path, fieldLabel: 'foto kedua');
      }

      final fields = <String, String>{'_method': 'PATCH'};
      if (name != null) fields['name'] = name.trim();
      if (unit != null) fields['unit'] = unit;
      if (conditionNote != null) fields['condition_note'] = conditionNote.trim();
      if (description != null) fields['description'] = description.trim();
      if (originalPrice != null) {
        fields['original_price'] = originalPrice.toString();
      }
      if (discountPrice != null) {
        fields['discount_price'] = discountPrice.toString();
      }
      if (stock != null) fields['stock'] = stock.toString();
      if (status != null) fields['status'] = status;
      if (pickupStart != null) fields['pickup_start'] = pickupStart.trim();
      if (pickupDeadline != null) {
        fields['pickup_deadline'] = pickupDeadline.trim();
      }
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

    // Jalur tanpa perubahan foto: cukup kirim PATCH JSON agar lebih ringan.
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name.trim();
    if (categoryIds != null) body['category_ids'] = categoryIds;
    if (unit != null) body['unit'] = unit;
    if (conditionNote != null) body['condition_note'] = conditionNote.trim();
    if (description != null) body['description'] = description.trim();
    if (originalPrice != null) body['original_price'] = originalPrice;
    if (discountPrice != null) body['discount_price'] = discountPrice;
    if (stock != null) body['stock'] = stock;
    if (status != null) body['status'] = status;
    if (pickupStart != null) body['pickup_start'] = pickupStart.trim();
    if (pickupDeadline != null) body['pickup_deadline'] = pickupDeadline.trim();

    final response = await authRepository.runAuthenticated(
      (token) => apiClient.patch(
        ApiEndpoints.sellerProductById(productId),
        body: body,
        authToken: token,
      ),
    );
    return ProductModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// #25 Mitra Penjual menghapus produk (soft delete; ditolak 409 jika masih ada pesanan aktif).
  Future<void> deleteProduct(int productId) async {
    await authRepository.runAuthenticated(
      (token) => apiClient.delete(
        ApiEndpoints.sellerProductById(productId),
        authToken: token,
      ),
    );
  }

  /// Pengecekan keberadaan file dan batas ukuran foto maksimal 2 MB di layer Repository.
  Future<void> _validatePhotoFile(
    String filePath, {
    required String fieldLabel,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'File $fieldLabel tidak ditemukan di perangkat.',
      );
    }

    final sizeBytes = await file.length();
    if (sizeBytes > AppConfig.maxPhotoSizeBytes) {
      throw ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Ukuran $fieldLabel melebihi batas maksimal 2 MB.',
      );
    }
  }
}
