import '../../data/repositories/product_repository.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';

// UseCase perantara CatalogViewModel <-> ProductRepository untuk katalog & detail produk.
class CatalogUseCase {
  final ProductRepository productRepository;

  const CatalogUseCase({required this.productRepository});

  // Baca 5 kategori langsung dari cache SSOT di ProductRepository
  List<CategoryModel> get categories => productRepository.cachedCategories;

  // Muat kategori (ke cache SSOT) & katalog halaman 1 secara bersamaan
  Future<ProductListResult> loadInitialCatalog({
    String? search,
    String? district,
    int? categoryId,
    int? storeId,
    bool availableNow = false,
    String sort = 'newest',
  }) async {
    final results = await Future.wait([
      productRepository.getCategories(),
      productRepository.getProducts(
        search: search,
        district: district,
        categoryId: categoryId,
        storeId: storeId,
        availableNow: availableNow,
        sort: sort,
        page: 1,
      ),
    ]);

    return results[1] as ProductListResult;
  }

  // Ambil daftar produk sesuai filter, sort, dan halaman
  Future<ProductListResult> getProducts({
    String? search,
    String? district,
    int? categoryId,
    int? storeId,
    bool availableNow = false,
    String sort = 'newest',
    int page = 1,
    int limit = 10,
  }) {
    return productRepository.getProducts(
      search: search,
      district: district,
      categoryId: categoryId,
      storeId: storeId,
      availableNow: availableNow,
      sort: sort,
      page: page,
      limit: limit,
    );
  }

  // Ambil detail lengkap 1 produk
  Future<ProductModel> getProductDetail(int productId) {
    return productRepository.getProductDetail(productId);
  }
}
