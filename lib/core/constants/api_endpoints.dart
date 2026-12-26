/// Daftar seluruh path API PanganLestari (25 endpoint) dalam satu tempat (SSOT).
///
/// Nomor (#1 sampai #25) mengikuti dokumen API Specification Doc v1.0
/// agar mudah dicocokkan saat pengembangan maupun saat demo ke dosen.
class ApiEndpoints {
  ApiEndpoints._();

  // Auth & Profil (#1 - #5)

  /// #1 [POST] Daftar akun Pembeli atau Mitra Penjual (publik).
  static const String register = '/auth/register';

  /// #2 [POST] Login dengan nomor WA dan kata sandi (publik).
  static const String login = '/auth/login';

  /// #3 [POST] Logout dan mencabut Bearer Token sesi aktif.
  static const String logout = '/auth/logout';

  /// #4 [GET] Mengambil profil user aktif, data lapak (seller), atau dampak (buyer).
  static const String me = '/auth/me';

  /// #5 [PATCH] Memperbarui nama dan/atau nomor WA akun aktif.
  static const String updateProfile = '/auth/profile';

  // Katalog & Produk (#6 - #10, #25)

  /// #6 [GET] Daftar 5 kategori baku bahan pangan (publik).
  static const String categories = '/categories';

  /// #7 [GET] Katalog produk tersedia dengan filter & sorting (publik).
  static const String products = '/products';

  /// #8 [GET] Detail lengkap 1 produk beserta kategori, foto, dan lapak (publik).
  static String productDetail(int productId) => '/products/$productId';

  /// #9 [POST multipart] Mitra Penjual mengunggah stok bahan baku baru.
  static const String sellerProducts = '/seller/products';

  /// #10 [PATCH / POST _method=PATCH] Ubah stok/harga/foto produk penjual.
  /// #25 [DELETE] Hapus produk penjual (soft delete).
  static String sellerProductById(int productId) => '/seller/products/$productId';

  // Pesanan, Rating & Laporan Pembeli (#11 - #18)

  /// #11 [POST] Checkout multi-item dari 1 lapak.
  /// #12 [GET] Daftar pesanan Pembeli (aktif / riwayat) + ringkasan impact.
  static const String orders = '/orders';

  /// #13 [GET] Detail tiket pesanan (kode PL-XXXX, daftar item, info lapak).
  static String orderDetail(int orderId) => '/orders/$orderId';

  /// #14 [PATCH] Perpanjang batas waktu pengambilan +45 menit (maks. 1x).
  static String extendOrder(int orderId) => '/orders/$orderId/extend';

  /// #15 [PATCH] Pembeli membatalkan pesanan aktif (stok otomatis dikembalikan).
  static String cancelOrder(int orderId) => '/orders/$orderId/cancel';

  /// #16 [POST] Pembeli mengirim rating (1-5) dan tag untuk pesanan selesai.
  static String orderRating(int orderId) => '/orders/$orderId/rating';

  /// #17 [GET] Daftar ulasan publik & ringkasan bintang suatu lapak (publik).
  static String storeRatings(int storeId) => '/stores/$storeId/ratings';

  /// #18 [POST multipart] Pembeli mengirim laporan kendala dari riwayat pesanan.
  static String orderReport(int orderId) => '/orders/$orderId/report';

  // Pesanan, Dasbor & Lapak Penjual (#19 - #24)

  /// #19 [GET] Daftar pesanan masuk / riwayat penjualan lapak + ringkasan omzet.
  static const String sellerOrders = '/seller/orders';

  /// #20 [GET] Validasi kode ambil PL-XXXX sebelum menerima pembayaran.
  static String checkPickupCode(String orderCode) =>
      '/seller/orders/check/${Uri.encodeComponent(orderCode.trim())}';

  /// #21 [PATCH] Konfirmasi serah terima bahan & pembayaran lunas di lapak.
  static String verifyOrder(String orderCode) =>
      '/seller/orders/${Uri.encodeComponent(orderCode.trim())}/verify';

  /// #22 [GET] Profil lapak, KPI dasbor, dan daftar produk milik penjual.
  static const String sellerDashboard = '/seller/dashboard';

  /// #23 [PATCH] Memperbarui profil lapak (nama, alamat, kecamatan, jam, maps).
  static const String sellerStore = '/seller/store';

  /// #24 [PATCH] Membuka atau menutup lapak sementara (is_open true/false).
  static const String sellerStoreStatus = '/seller/store/status';
}
