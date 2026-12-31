import '../../core/constants/app_constants.dart';
import '../../core/errors/api_exception.dart';
import '../../core/utils/validators.dart';
import '../../data/repositories/product_repository.dart';
import '../../data/repositories/seller_repository.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../models/seller_dashboard_model.dart';
import '../models/store_model.dart';

// UseCase perantara SellerDashboardViewModel <-> SellerRepository & ProductRepository.
// Menggabungkan data dasbor + cache kategori (SSOT) dan memvalidasi aturan produk & profil lapak.
class SellerDashboardUseCase {
  final SellerRepository sellerRepository;
  final ProductRepository productRepository;

  const SellerDashboardUseCase({
    required this.sellerRepository,
    required this.productRepository,
  });

  // Baca 5 kategori langsung dari cache SSOT di ProductRepository
  List<CategoryModel> get categories => productRepository.cachedCategories;

  // Muat dasbor lapak sekaligus pastikan cache 5 kategori sudah terisi
  Future<SellerDashboardModel> loadDashboard() async {
    final results = await Future.wait([
      sellerRepository.getSellerDashboard(),
      productRepository.getCategories(),
    ]);

    return results[0] as SellerDashboardModel;
  }

  // Buka atau tutup lapak sementara
  Future<void> toggleStoreStatus({required bool isOpen}) {
    return sellerRepository.toggleStoreStatus(isOpen: isOpen);
  }

  // Validasi profil lapak & kecamatan Makassar sebelum dikirim ke server
  Future<StoreModel> updateStoreProfile({
    String? storeName,
    String? address,
    String? district,
    String? pickupHours,
    String? mapsUrl,
  }) async {
    String? validatedStoreName;
    String? validatedAddress;
    String? validatedDistrict;
    String? validatedPickupHours;
    String? validatedMapsUrl;

    if (storeName != null && storeName.trim().isNotEmpty) {
      validatedStoreName = storeName.trim();
    }
    if (address != null && address.trim().isNotEmpty) {
      validatedAddress = address.trim();
    }
    if (district != null && district.trim().isNotEmpty) {
      validatedDistrict = AppValidators.matchMakassarDistrict(district);
      if (validatedDistrict == null) {
        throw const ApiException(
          statusCode: 422,
          errorCode: 'VALIDATION_ERROR',
          message: 'Pilih kecamatan Makassar yang valid.',
        );
      }
    }
    if (pickupHours != null && pickupHours.trim().isNotEmpty) {
      validatedPickupHours = pickupHours.trim();
    }
    if (mapsUrl != null) {
      validatedMapsUrl = mapsUrl.trim();
    }

    if (validatedStoreName == null &&
        validatedAddress == null &&
        validatedDistrict == null &&
        validatedPickupHours == null &&
        validatedMapsUrl == null) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Minimal ubah satu informasi profil lapak.',
      );
    }

    return sellerRepository.updateStoreProfile(
      storeName: validatedStoreName,
      address: validatedAddress,
      district: validatedDistrict,
      pickupHours: validatedPickupHours,
      mapsUrl: validatedMapsUrl,
    );
  }

  // Validasi semua aturan produk baru (harga, diskon, stok, satuan, kategori, & foto <= 2 MB)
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
    final trimmedName = name.trim();
    final trimmedCondition = conditionNote.trim();

    if (trimmedName.isEmpty || trimmedCondition.isEmpty) {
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
        message:
            'Harga diskon minimal Rp 500 dan harus lebih murah dari harga normal.',
      );
    }
    if (stock < 1) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Stok awal minimal 1.',
      );
    }

    await AppValidators.validatePhotoFile(photoPath, fieldLabel: 'foto utama');
    if (photo2Path != null && photo2Path.isNotEmpty) {
      await AppValidators.validatePhotoFile(
        photo2Path,
        fieldLabel: 'foto kedua',
      );
    }

    final trimmedDescription = description?.trim();
    return productRepository.createProduct(
      name: trimmedName,
      categoryIds: categoryIds,
      unit: unit,
      conditionNote: trimmedCondition,
      description: (trimmedDescription != null && trimmedDescription.isNotEmpty)
          ? trimmedDescription
          : null,
      originalPrice: originalPrice,
      discountPrice: discountPrice,
      stock: stock,
      pickupStart: pickupStart.trim(),
      pickupDeadline: pickupDeadline.trim(),
      photoPath: photoPath,
      photo2Path: (photo2Path != null && photo2Path.isNotEmpty)
          ? photo2Path
          : null,
    );
  }

  // Validasi aturan edit produk (satuan, stok, harga diskon, & foto <= 2 MB)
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

    if (photoPath != null && photoPath.isNotEmpty) {
      await AppValidators.validatePhotoFile(
        photoPath,
        fieldLabel: 'foto utama',
      );
    }
    if (photo2Path != null && photo2Path.isNotEmpty) {
      await AppValidators.validatePhotoFile(
        photo2Path,
        fieldLabel: 'foto kedua',
      );
    }

    return productRepository.updateProduct(
      productId: productId,
      name: name?.trim(),
      categoryIds: categoryIds,
      unit: unit,
      conditionNote: conditionNote?.trim(),
      description: description?.trim(),
      originalPrice: originalPrice,
      discountPrice: discountPrice,
      stock: stock,
      status: status,
      pickupStart: pickupStart?.trim(),
      pickupDeadline: pickupDeadline?.trim(),
      photoPath: photoPath,
      photo2Path: photo2Path,
      removePhoto2: removePhoto2,
    );
  }

  // Hapus produk dari lapak
  Future<void> deleteProduct(int productId) {
    return productRepository.deleteProduct(productId);
  }
}

