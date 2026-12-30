import 'package:flutter/foundation.dart';

import '../../core/errors/api_exception.dart';
import '../../data/repositories/product_repository.dart';
import '../../domain/models/category_model.dart';
import '../../domain/models/pagination_meta.dart';
import '../../domain/models/product_model.dart';

// ViewModel halaman katalog, pencarian, filter, pagination, dan detail produk Pembeli.
class CatalogViewModel extends ChangeNotifier {
  final ProductRepository productRepository;

  List<CategoryModel> _categories = const [];
  List<ProductModel> _products = const [];
  PaginationMeta? _meta;
  ProductModel? _selectedProduct;

  // Filter aktif (tiap ganti filter, halaman otomatis balik ke 1)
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

  List<CategoryModel> get categories => _categories;
  List<ProductModel> get products => _products;
  PaginationMeta? get meta => _meta;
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

  bool get hasNextPage => _meta?.hasNextPage ?? false;

  // Cek apakah ada filter aktif (untuk menampilkan tombol reset filter di UI)
  bool get hasActiveFilter =>
      _searchQuery.isNotEmpty ||
      _selectedDistrict != null ||
      _selectedCategoryId != null ||
      _selectedStoreId != null ||
      _availableNowOnly ||
      _sortBy != 'newest';

  // Muat 5 kategori dan halaman pertama katalog bersamaan saat beranda dibuka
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

  // Ambil katalog sesuai filter aktif (resetPage: true = mulai lagi dari halaman 1)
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

  // Muat halaman berikutnya saat user scroll ke bawah
  Future<void> loadMoreProducts() => loadProducts(resetPage: false);

  Future<void> setSearchQuery(String query) {
    _searchQuery = query.trim();
    return loadProducts(resetPage: true);
  }

  Future<void> setDistrict(String? district) {
    _selectedDistrict = district;
    return loadProducts(resetPage: true);
  }

  Future<void> setCategory(int? categoryId) {
    _selectedCategoryId = categoryId;
    return loadProducts(resetPage: true);
  }

  Future<void> setStoreFilter(int? storeId) {
    _selectedStoreId = storeId;
    return loadProducts(resetPage: true);
  }

  Future<void> setAvailableNowOnly(bool value) {
    _availableNowOnly = value;
    return loadProducts(resetPage: true);
  }

  Future<void> setSortBy(String sort) {
    _sortBy = sort;
    return loadProducts(resetPage: true);
  }

  Future<void> resetFilters() {
    _searchQuery = '';
    _selectedDistrict = null;
    _selectedCategoryId = null;
    _selectedStoreId = null;
    _availableNowOnly = false;
    _sortBy = 'newest';
    return loadProducts(resetPage: true);
  }

  // Ambil detail lengkap 1 produk saat kartu diklik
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

  void clearSelectedProduct() {
    _selectedProduct = null;
    notifyListeners();
  }
}
