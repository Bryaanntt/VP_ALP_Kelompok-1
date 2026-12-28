import 'package:flutter/foundation.dart';

import '../../core/errors/api_exception.dart';
import '../../data/repositories/product_repository.dart';
import '../../domain/models/category_model.dart';
import '../../domain/models/pagination_meta.dart';
import '../../domain/models/product_model.dart';

/// ViewModel halaman Beranda / Katalog & Detail Produk di sisi Pembeli.
///
/// Mengelola 5 kategori baku, daftar produk dengan pencarian/filter/sorting/pagination,
/// serta data detail ketika pembeli membuka salah satu kartu produk.
class CatalogViewModel extends ChangeNotifier {
  final ProductRepository productRepository;

  List<CategoryModel> _categories = const [];
  List<ProductModel> _products = const [];
  PaginationMeta? _meta;
  ProductModel? _selectedProduct;

  // State filter aktif (setiap perubahan filter otomatis mereset halaman ke 1).
  String _searchQuery = '';
  String? _selectedDistrict;
  int? _selectedCategoryId;
  int? _selectedStoreId;
  bool _availableNowOnly = false;
  String _sortBy = 'newest';

  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isLoadingDetail = false;
  String? _errorMessage;

  CatalogViewModel({required this.productRepository});

  /// Daftar 5 kategori bahan pangan untuk chip filter di beranda.
  List<CategoryModel> get categories => _categories;

  /// Daftar produk yang sedang tampil di layar katalog.
  List<ProductModel> get products => _products;

  /// Informasi halaman saat ini (currentPage, lastPage, total).
  PaginationMeta? get meta => _meta;

  /// Detail lengkap produk yang sedang dibuka di halaman Detail Produk.
  ProductModel? get selectedProduct => _selectedProduct;

  String get searchQuery => _searchQuery;
  String? get selectedDistrict => _selectedDistrict;
  int? get selectedCategoryId => _selectedCategoryId;
  int? get selectedStoreId => _selectedStoreId;
  bool get availableNowOnly => _availableNowOnly;
  String get sortBy => _sortBy;

  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isLoadingDetail => _isLoadingDetail;
  String? get errorMessage => _errorMessage;

  /// True jika masih ada halaman produk berikutnya yang bisa dimuat.
  bool get hasNextPage => _meta?.hasNextPage ?? false;

  /// True jika ada minimal 1 filter/pencarian aktif (berguna untuk tombol "Reset Filter").
  bool get hasActiveFilter =>
      _searchQuery.isNotEmpty ||
      _selectedDistrict != null ||
      _selectedCategoryId != null ||
      _selectedStoreId != null ||
      _availableNowOnly ||
      _sortBy != 'newest';

  /// Memuat kategori dan halaman pertama katalog sekaligus saat beranda pertama kali dibuka.
  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        productRepository.getCategories(),
        productRepository.getProducts(
          search: _searchQuery,
          district: _selectedDistrict,
          categoryId: _selectedCategoryId,
          storeId: _selectedStoreId,
          availableNow: _availableNowOnly,
          sort: _sortBy,
          page: 1,
        ),
      ]);

      _categories = results[0] as List<CategoryModel>;
      final listResult = results[1] as ProductListResult;
      _products = listResult.products;
      _meta = listResult.meta;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat katalog produk.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Memuat daftar produk sesuai filter aktif (`resetPage: true` untuk halaman 1 / pull-to-refresh).
  Future<void> loadProducts({bool resetPage = true}) async {
    if (resetPage) {
      _isLoading = true;
      _errorMessage = null;
    } else {
      if (_isLoading || _isLoadingMore || !hasNextPage) return;
      _isLoadingMore = true;
    }
    notifyListeners();

    final targetPage = resetPage ? 1 : ((_meta?.currentPage ?? 1) + 1);

    try {
      final result = await productRepository.getProducts(
        search: _searchQuery,
        district: _selectedDistrict,
        categoryId: _selectedCategoryId,
        storeId: _selectedStoreId,
        availableNow: _availableNowOnly,
        sort: _sortBy,
        page: targetPage,
      );

      if (resetPage) {
        _products = result.products;
      } else {
        _products = [..._products, ...result.products];
      }
      _meta = result.meta;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat daftar produk.';
    } finally {
      _isLoading = false;
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  /// Memuat halaman berikutnya ketika pengguna mencapai bagian bawah daftar katalog.
  Future<void> loadMoreProducts() => loadProducts(resetPage: false);

  /// Mengubah kata kunci pencarian lalu langsung memuat ulang dari halaman 1.
  Future<void> setSearchQuery(String query) {
    _searchQuery = query.trim();
    return loadProducts(resetPage: true);
  }

  /// Memilih filter kecamatan Makassar (kirim null untuk menampilkan semua kecamatan).
  Future<void> setDistrict(String? district) {
    _selectedDistrict = district;
    return loadProducts(resetPage: true);
  }

  /// Memilih filter kategori (kirim null untuk menampilkan semua kategori).
  Future<void> setCategory(int? categoryId) {
    _selectedCategoryId = categoryId;
    return loadProducts(resetPage: true);
  }

  /// Memfilter produk khusus dari 1 lapak tertentu (kirim null untuk semua lapak).
  Future<void> setStoreFilter(int? storeId) {
    _selectedStoreId = storeId;
    return loadProducts(resetPage: true);
  }

  /// Mengaktifkan/mematikan filter produk yang sesi pengambilannya sedang aktif sekarang.
  Future<void> setAvailableNowOnly(bool value) {
    _availableNowOnly = value;
    return loadProducts(resetPage: true);
  }

  /// Mengubah urutan katalog (`newest`, `cheapest`, `highest_discount`, `highest_rating`).
  Future<void> setSortBy(String sort) {
    _sortBy = sort;
    return loadProducts(resetPage: true);
  }

  /// Mengembalikan semua filter ke pengaturan awal lalu memuat ulang halaman 1.
  Future<void> resetFilters() {
    _searchQuery = '';
    _selectedDistrict = null;
    _selectedCategoryId = null;
    _selectedStoreId = null;
    _availableNowOnly = false;
    _sortBy = 'newest';
    return loadProducts(resetPage: true);
  }

  /// Memuat detail lengkap 1 produk saat kartu produk dibuka oleh pembeli.
  Future<void> loadProductDetail(int productId) async {
    _isLoadingDetail = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _selectedProduct = await productRepository.getProductDetail(productId);
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat detail produk.';
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  /// Membersihkan data detail produk saat keluar dari halaman Detail Produk.
  void clearSelectedProduct() {
    _selectedProduct = null;
    notifyListeners();
  }
}
