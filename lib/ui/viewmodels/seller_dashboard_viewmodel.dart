import 'package:flutter/foundation.dart';

import '../../core/errors/api_exception.dart';
import '../../domain/models/category_model.dart';
import '../../domain/models/product_model.dart';
import '../../domain/models/seller_dashboard_model.dart';
import '../../domain/models/store_model.dart';
import '../../domain/usecases/seller_dashboard_usecase.dart';
import 'auth_viewmodel.dart';

// ViewModel halaman dasbor, profil lapak, dan kelola stok produk di sisi Penjual.
class SellerDashboardViewModel extends ChangeNotifier {
  final SellerDashboardUseCase sellerDashboardUseCase;
  final AuthViewModel authViewModel;

  SellerDashboardSummary? _summary;
  List<ProductModel> _products = const [];

  bool _isLoading = false;
  bool _isTogglingStatus = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  ApiException? _lastApiError;

  SellerDashboardViewModel({
    required this.sellerDashboardUseCase,
    required this.authViewModel,
  });

  // Baca data lapak & kategori langsung dari sumber SSOT (AuthRepository & ProductRepository)
  StoreModel? get store => authViewModel.currentUser?.store;
  SellerDashboardSummary? get summary => _summary;
  List<ProductModel> get products => _products;
  List<CategoryModel> get categories => sellerDashboardUseCase.categories;

  bool get isLoading => _isLoading;
  bool get isTogglingStatus => _isTogglingStatus;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  // Ambil pesan error per kolom form langsung lewat ApiException.getFieldError
  String? getFieldError(String fieldName) =>
      _lastApiError?.getFieldError(fieldName);

  // Ambil data dasbor lapak, daftar produk, dan pastikan cache 5 kategori terisi
  Future<void> loadDashboard() async {
    _isLoading = true;
    _clearErrorState();
    notifyListeners();

    try {
      final dashboard = await sellerDashboardUseCase.loadDashboard();

      _summary = dashboard.summary;
      _products = dashboard.products;

      authViewModel.syncFromRepository();
    } on ApiException catch (error) {
      _setErrorFromException(error);
    } catch (_) {
      _errorMessage = 'Gagal memuat data dasbor lapak.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Buka atau tutup lapak sementara lewat switch
  Future<bool> toggleStoreStatus(bool isOpen) async {
    _isTogglingStatus = true;
    _clearErrorState();
    notifyListeners();

    try {
      await sellerDashboardUseCase.toggleStoreStatus(isOpen: isOpen);
      authViewModel.syncFromRepository();
      return true;
    } on ApiException catch (error) {
      _setErrorFromException(error);
      return false;
    } catch (_) {
      _errorMessage = 'Gagal memperbarui status buka/tutup lapak.';
      return false;
    } finally {
      _isTogglingStatus = false;
      notifyListeners();
    }
  }

  // Edit profil lapak lalu sync ke AuthViewModel
  Future<bool> updateStoreProfile({
    String? storeName,
    String? address,
    String? district,
    String? pickupHours,
    String? mapsUrl,
  }) async {
    _isSubmitting = true;
    _clearErrorState();
    notifyListeners();

    try {
      await sellerDashboardUseCase.updateStoreProfile(
        storeName: storeName,
        address: address,
        district: district,
        pickupHours: pickupHours,
        mapsUrl: mapsUrl,
      );
      authViewModel.syncFromRepository();
      return true;
    } on ApiException catch (error) {
      _setErrorFromException(error);
      return false;
    } catch (_) {
      _errorMessage = 'Gagal memperbarui profil lapak.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // Tambah produk baru ke lapak
  Future<ProductModel?> createProduct({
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
    _isSubmitting = true;
    _clearErrorState();
    notifyListeners();

    try {
      final createdProduct = await sellerDashboardUseCase.createProduct(
        name: name,
        categoryIds: categoryIds,
        unit: unit,
        conditionNote: conditionNote,
        description: description,
        originalPrice: originalPrice,
        discountPrice: discountPrice,
        stock: stock,
        pickupStart: pickupStart,
        pickupDeadline: pickupDeadline,
        photoPath: photoPath,
        photo2Path: photo2Path,
      );

      _products = [createdProduct, ..._products];
      await _refreshDashboardSummarySilently();
      return createdProduct;
    } on ApiException catch (error) {
      _setErrorFromException(error);
      return null;
    } catch (_) {
      _errorMessage = 'Gagal menambahkan produk baru.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // Edit stok, harga, kategori, status, atau foto produk
  Future<ProductModel?> updateProduct({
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
    _isSubmitting = true;
    _clearErrorState();
    notifyListeners();

    try {
      final updatedProduct = await sellerDashboardUseCase.updateProduct(
        productId: productId,
        name: name,
        categoryIds: categoryIds,
        unit: unit,
        conditionNote: conditionNote,
        description: description,
        originalPrice: originalPrice,
        discountPrice: discountPrice,
        stock: stock,
        status: status,
        pickupStart: pickupStart,
        pickupDeadline: pickupDeadline,
        photoPath: photoPath,
        photo2Path: photo2Path,
        removePhoto2: removePhoto2,
      );

      _products = _products.map((product) {
        return product.id == productId ? updatedProduct : product;
      }).toList();
      await _refreshDashboardSummarySilently();
      return updatedProduct;
    } on ApiException catch (error) {
      _setErrorFromException(error);
      return null;
    } catch (_) {
      _errorMessage = 'Gagal memperbarui data produk.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // Hapus produk dari lapak (ditolak server kalau masih ada pesanan aktif)
  Future<bool> deleteProduct(int productId) async {
    _isSubmitting = true;
    _clearErrorState();
    notifyListeners();

    try {
      await sellerDashboardUseCase.deleteProduct(productId);
      _products = _products.where((product) => product.id != productId).toList();
      await _refreshDashboardSummarySilently();
      return true;
    } on ApiException catch (error) {
      _setErrorFromException(error);
      return false;
    } catch (_) {
      _errorMessage = 'Gagal menghapus produk.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage == null && _lastApiError == null) return;
    _clearErrorState();
    notifyListeners();
  }

  // Refresh KPI dasbor di belakang layar tanpa bikin halaman loading penuh
  Future<void> _refreshDashboardSummarySilently() async {
    try {
      final dashboard = await sellerDashboardUseCase.loadDashboard();
      _summary = dashboard.summary;
      _products = dashboard.products;
      authViewModel.syncFromRepository();
    } catch (_) {
      // Abaikan kalau gagal; daftar lokal sudah kita update
    }
  }

  void _setErrorFromException(ApiException error) {
    _errorMessage = error.message;
    _lastApiError = error;
  }

  void _clearErrorState() {
    _errorMessage = null;
    _lastApiError = null;
  }
}
