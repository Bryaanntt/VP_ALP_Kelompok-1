import 'package:flutter/foundation.dart';

import '../../core/errors/api_exception.dart';
import '../../data/repositories/buyer_order_repository.dart';
import '../../domain/models/cart_item_model.dart';
import '../../domain/models/order_model.dart';
import '../../domain/models/product_model.dart';

// ViewModel keranjang belanja lokal Pembeli (1 keranjang cuma boleh dari 1 lapak).
class CartViewModel extends ChangeNotifier {
  final BuyerOrderRepository buyerOrderRepository;

  int? _storeId;
  String? _storeName;
  final List<CartItemModel> _items = [];

  bool _isCheckingOut = false;
  String? _errorMessage;
  String? _lastErrorCode;

  CartViewModel({required this.buyerOrderRepository});

  int? get storeId => _storeId;
  String? get storeName => _storeName;
  List<CartItemModel> get items => List.unmodifiable(_items);

  bool get isEmpty => _items.isEmpty;
  bool get isCheckingOut => _isCheckingOut;
  String? get errorMessage => _errorMessage;
  String? get lastErrorCode => _lastErrorCode;

  // Hitungan ringkas untuk badge keranjang & ringkasan total harga
  int get totalQuantity =>
      _items.fold(0, (sum, item) => sum + item.quantity);

  int get totalPrice =>
      _items.fold(0, (sum, item) => sum + item.subtotal);

  int get totalSavings =>
      _items.fold(0, (sum, item) => sum + item.totalSavings);

  double get totalWeightKg =>
      _items.fold(0.0, (sum, item) => sum + item.totalWeightKg);

  // Cek jumlah 1 produk yang sudah ada di keranjang (0 kalau belum masuk)
  int getItemQuantity(int productId) {
    final index = _items.indexWhere((item) => item.productId == productId);
    if (index == -1) return 0;
    return _items[index].quantity;
  }

  // Cek apakah produk baru berasal dari lapak berbeda (untuk dialog konfirmasi ganti lapak)
  bool isFromDifferentStore(int incomingStoreId) {
    return _storeId != null && _items.isNotEmpty && _storeId != incomingStoreId;
  }

  // Tambah produk ke keranjang; return false kalau beda lapak dan belum diizinkan ganti
  bool addProduct(
    ProductModel product, {
    int quantity = 1,
    bool replaceIfDifferentStore = false,
  }) {
    _clearError();

    final productStore = product.store;
    if (productStore == null) {
      _errorMessage = 'Data lapak produk tidak ditemukan.';
      notifyListeners();
      return false;
    }
    if (!product.isAvailable || quantity < 1) {
      _errorMessage = 'Stok produk sedang habis.';
      notifyListeners();
      return false;
    }

    if (isFromDifferentStore(productStore.id)) {
      if (!replaceIfDifferentStore) {
        return false;
      }
      _items.clear();
    }

    _storeId = productStore.id;
    _storeName = productStore.storeName;

    final existingIndex =
        _items.indexWhere((item) => item.productId == product.id);

    if (existingIndex != -1) {
      final existing = _items[existingIndex];
      final targetQty = existing.quantity + quantity;
      final clampedQty = targetQty > product.stock ? product.stock : targetQty;

      _items[existingIndex] = existing.copyWith(
        quantity: clampedQty,
        maxStock: product.stock,
      );
    } else {
      final clampedQty = quantity > product.stock ? product.stock : quantity;
      _items.add(CartItemModel.fromProduct(product, quantity: clampedQty));
    }

    notifyListeners();
    return true;
  }

  // Tambah 1 qty item (dibatasi stok maksimal kalau ada)
  void incrementQuantity(int productId) {
    final index = _items.indexWhere((item) => item.productId == productId);
    if (index == -1) return;

    final item = _items[index];
    if (item.maxStock != null && item.quantity >= item.maxStock!) {
      _errorMessage = 'Jumlah sudah mencapai batas stok tersedia (${item.maxStock}).';
      notifyListeners();
      return;
    }

    _clearError();
    _items[index] = item.copyWith(quantity: item.quantity + 1);
    notifyListeners();
  }

  // Kurangi 1 qty item (otomatis terhapus kalau tinggal 1 lalu dikurangi)
  void decrementQuantity(int productId) {
    final index = _items.indexWhere((item) => item.productId == productId);
    if (index == -1) return;

    _clearError();
    final item = _items[index];
    if (item.quantity <= 1) {
      removeItem(productId);
      return;
    }

    _items[index] = item.copyWith(quantity: item.quantity - 1);
    notifyListeners();
  }

  void removeItem(int productId) {
    _clearError();
    _items.removeWhere((item) => item.productId == productId);
    if (_items.isEmpty) {
      _storeId = null;
      _storeName = null;
    }
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    _storeId = null;
    _storeName = null;
    _clearError();
    notifyListeners();
  }

  // Isi ulang keranjang dari detail pesanan lama (fitur tombol "Pesan Lagi")
  bool reorderFromOrder(OrderModel order) {
    _clearError();
    if (order.items.isEmpty) {
      _errorMessage = 'Daftar barang pada pesanan tidak ditemukan.';
      notifyListeners();
      return false;
    }

    _items
      ..clear()
      ..addAll(order.items.map(CartItemModel.fromOrderItem));
    _storeId = order.storeId;
    _storeName = order.displayStoreName;
    notifyListeners();
    return true;
  }

  // Kirim isi keranjang ke server untuk buat pesanan baru, lalu kosongkan keranjang kalau sukses
  Future<OrderModel?> checkout() async {
    if (_storeId == null || _items.isEmpty) {
      _errorMessage = 'Keranjang masih kosong.';
      notifyListeners();
      return null;
    }

    _isCheckingOut = true;
    _clearError();
    notifyListeners();

    try {
      final createdOrder = await buyerOrderRepository.createOrder(
        storeId: _storeId!,
        items: _items,
      );

      _items.clear();
      _storeId = null;
      _storeName = null;
      return createdOrder;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      _lastErrorCode = error.errorCode;
      return null;
    } catch (_) {
      _errorMessage = 'Gagal membuat pesanan. Silakan coba lagi.';
      return null;
    } finally {
      _isCheckingOut = false;
      notifyListeners();
    }
  }

  void _clearError() {
    _errorMessage = null;
    _lastErrorCode = null;
  }
}
