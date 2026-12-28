import 'package:flutter/foundation.dart';

import '../../core/errors/api_exception.dart';
import '../../data/repositories/buyer_order_repository.dart';
import '../../domain/models/cart_item_model.dart';
import '../../domain/models/order_model.dart';
import '../../domain/models/product_model.dart';

/// ViewModel Keranjang Belanja Lokal di sisi Pembeli (Single Source of Truth keranjang).
///
/// Aturan utama yang dijaga class ini:
/// 1. Satu keranjang hanya boleh berisi produk dari 1 lapak yang sama.
/// 2. Jumlah item tidak boleh melebihi stok produk yang tersedia.
/// 3. Mendukung fitur "Pesan Lagi" dengan mengisi ulang keranjang dari riwayat [OrderModel].
/// 4. Setelah checkout berhasil, keranjang otomatis dikosongkan.
class CartViewModel extends ChangeNotifier {
  final BuyerOrderRepository buyerOrderRepository;

  int? _storeId;
  String? _storeName;
  final List<CartItemModel> _items = [];

  bool _isCheckingOut = false;
  String? _errorMessage;
  String? _lastErrorCode;

  CartViewModel({required this.buyerOrderRepository});

  /// ID lapak aktif yang produknya sedang ada di keranjang (null jika keranjang kosong).
  int? get storeId => _storeId;

  /// Nama lapak aktif untuk ditampilkan di header halaman keranjang.
  String? get storeName => _storeName;

  /// Daftar item keranjang (read-only agar hanya bisa diubah lewat method di ViewModel ini).
  List<CartItemModel> get items => List.unmodifiable(_items);

  bool get isEmpty => _items.isEmpty;
  bool get isCheckingOut => _isCheckingOut;
  String? get errorMessage => _errorMessage;

  /// Kode error bisnis terakhir saat checkout (misal `STORE_CLOSED`, `INSUFFICIENT_STOCK`).
  String? get lastErrorCode => _lastErrorCode;

  /// Total jumlah seluruh unit barang di keranjang (dipakai untuk angka badge ikon keranjang).
  int get totalQuantity =>
      _items.fold(0, (sum, item) => sum + item.quantity);

  /// Total harga diskon yang akan dibayar pembeli di lapak (dalam Rupiah).
  int get totalPrice =>
      _items.fold(0, (sum, item) => sum + item.subtotal);

  /// Total penghematan uang dibandingkan harga normal (dalam Rupiah).
  int get totalSavings =>
      _items.fold(0, (sum, item) => sum + item.totalSavings);

  /// Total berat bahan pangan yang akan diselamatkan dari keranjang ini (dalam kg).
  double get totalWeightKg =>
      _items.fold(0.0, (sum, item) => sum + item.totalWeightKg);

  /// Mengambil jumlah unit produk tertentu yang saat ini ada di keranjang (0 jika belum ada).
  int getItemQuantity(int productId) {
    final index = _items.indexWhere((item) => item.productId == productId);
    if (index == -1) return 0;
    return _items[index].quantity;
  }

  /// Mengecek apakah produk yang akan ditambahkan berasal dari lapak berbeda dengan keranjang saat ini.
  /// View bisa memakai ini untuk menampilkan dialog konfirmasi "Ganti isi keranjang?".
  bool isFromDifferentStore(int incomingStoreId) {
    return _storeId != null && _items.isNotEmpty && _storeId != incomingStoreId;
  }

  /// Menambahkan produk ke keranjang lokal.
  ///
  /// Mengembalikan `false` jika produk berasal dari lapak berbeda dan [replaceIfDifferentStore]
  /// masih `false`, atau jika stok tidak tersedia.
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

  /// Menambah jumlah 1 unit pada item di keranjang (tetap dibatasi oleh stok maksimal jika ada).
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

  /// Mengurangi jumlah 1 unit pada item di keranjang (otomatis terhapus jika turun di bawah 1).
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

  /// Menghapus 1 jenis produk dari keranjang.
  void removeItem(int productId) {
    _clearError();
    _items.removeWhere((item) => item.productId == productId);
    if (_items.isEmpty) {
      _storeId = null;
      _storeName = null;
    }
    notifyListeners();
  }

  /// Mengosongkan seluruh isi keranjang.
  void clearCart() {
    _items.clear();
    _storeId = null;
    _storeName = null;
    _clearError();
    notifyListeners();
  }

  /// Mengisi ulang keranjang dari detail pesanan lama (fitur tombol "Pesan Lagi").
  /// Mengembalikan `false` jika [order.items] kosong (artinya detail order perlu dimuat dulu).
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

  /// Mengirim seluruh isi keranjang ke server untuk membuat pesanan baru.
  /// Mengembalikan [OrderModel] baru jika sukses (sekaligus mengosongkan keranjang), atau null jika gagal.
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

      // Kosongkan keranjang setelah pesanan resmi tercatat di server.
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
