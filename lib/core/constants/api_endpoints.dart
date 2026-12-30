// Kumpulan semua path URL API (27 endpoint) biar tidak ditulis berulang di file lain.
class ApiEndpoints {
  ApiEndpoints._();

  // Auth & Profil (#1 - #5)
  static const String register = '/auth/register'; // POST (publik)
  static const String login = '/auth/login'; // POST (publik)
  static const String logout = '/auth/logout'; // POST
  static const String me = '/auth/me'; // GET profil aktif
  static const String updateProfile = '/auth/profile'; // PATCH

  // Katalog & Produk (#6 - #10, #25)
  static const String categories = '/categories'; // GET (publik)
  static const String products = '/products'; // GET katalog (publik)
  static String productDetail(int productId) => '/products/$productId'; // GET (publik)
  static const String sellerProducts = '/seller/products'; // POST tambah produk (multipart)
  static String sellerProductById(int productId) =>
      '/seller/products/$productId'; // PATCH edit produk / DELETE hapus produk

  // Pesanan, Rating & Laporan Pembeli (#11 - #18)
  static const String orders = '/orders'; // POST checkout / GET daftar pesanan
  static String orderDetail(int orderId) => '/orders/$orderId'; // GET detail tiket
  static String extendOrder(int orderId) => '/orders/$orderId/extend'; // PATCH +45 menit
  static String cancelOrder(int orderId) => '/orders/$orderId/cancel'; // PATCH batal
  static String orderRating(int orderId) => '/orders/$orderId/rating'; // POST rating
  static String storeRatings(int storeId) => '/stores/$storeId/ratings'; // GET ulasan (publik)
  static String orderReport(int orderId) => '/orders/$orderId/report'; // POST laporan (multipart)

  // Pesanan, Dasbor & Lapak Penjual (#19 - #24)
  static const String sellerOrders = '/seller/orders'; // GET pesanan lapak
  static String checkPickupCode(String orderCode) =>
      '/seller/orders/check/${Uri.encodeComponent(orderCode.trim())}'; // GET cek kode PL-XXXX
  static String verifyOrder(String orderCode) =>
      '/seller/orders/${Uri.encodeComponent(orderCode.trim())}/verify'; // PATCH konfirmasi lunas
  static const String sellerDashboard = '/seller/dashboard'; // GET dasbor & stok
  static const String sellerStore = '/seller/store'; // PATCH edit profil lapak
  static const String sellerStoreStatus = '/seller/store/status'; // PATCH buka/tutup lapak

  // Panel Admin (#26 - #27)
  static const String adminReports = '/admin/reports'; // GET daftar & hitungan laporan
  static String adminReportDetail(int reportId) =>
      '/admin/reports/$reportId'; // GET detail laporan + info lapak
}
