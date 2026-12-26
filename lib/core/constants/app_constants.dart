/// Kumpulan nilai tetap (konstanta) & aturan bisnis PanganLestari (SSOT).
///
/// Dengan meletakkan daftar kecamatan, satuan berat, status, dan label di sini,
/// kita menghindari salah ketik string (typo) di berbagai halaman View maupun ViewModel.
class AppConstants {
  AppConstants._();

  // Role akun (1 akun = 1 role permanen)
  static const String roleBuyer = 'buyer';
  static const String roleSeller = 'seller';

  // 15 kecamatan baku Kota Makassar (dipakai di dropdown Register Seller #1, Filter Katalog #7, dan Edit Lapak #23)
  static const List<String> makassarDistricts = [
    'Biringkanaya',
    'Bontoala',
    'Kepulauan Sangkarrang',
    'Makassar',
    'Mamajang',
    'Manggala',
    'Mariso',
    'Panakkukang',
    'Rappocini',
    'Tallo',
    'Tamalanrea',
    'Tamalate',
    'Ujung Pandang',
    'Ujung Tanah',
    'Wajo',
  ];

  // 3 satuan berat baku produk (#9 create product, #10 update product)
  static const List<String> productUnits = [
    '250 gr',
    '500 gr',
    '1 kg',
  ];

  /// Konversi otomatis satuan baku ke kilogram (sesuai spesifikasi API).
  static const Map<String, double> unitWeightInKg = {
    '250 gr': 0.25,
    '500 gr': 0.5,
    '1 kg': 1.0,
  };

  // Status & urutan katalog produk (#7, #10)
  static const String productStatusAvailable = 'available';
  static const String productStatusSoldOut = 'sold_out';

  /// Nilai query parameter `sort` beserta label ramah pengguna untuk UI.
  static const Map<String, String> productSortLabels = {
    'newest': 'Terbaru',
    'cheapest': 'Termurah',
    'highest_discount': 'Diskon Terbesar',
    'highest_rating': 'Rating Tertinggi',
  };

  // Status pesanan & metode pembayaran (#11 - #21)
  static const String orderStatusReadyPickup = 'ready_pickup';
  static const String orderStatusCompleted = 'completed';
  static const String orderStatusCancelled = 'cancelled';
  static const String orderStatusExpired = 'expired';

  static const String paymentMethodTunai = 'tunai';
  static const String paymentMethodQrisLapak = 'qris_lapak';

  static const Map<String, String> paymentMethodLabels = {
    paymentMethodTunai: 'Tunai di Lapak',
    paymentMethodQrisLapak: 'QRIS Lapak',
  };

  // Tag rating (#16, #17) & alasan laporan (#18)
  static const Map<String, String> ratingTagLabels = {
    'sesuai_foto': 'Sesuai Foto',
    'layak_masak': 'Layak Masak',
    'penjual_ramah': 'Penjual Ramah',
    'ambil_cepat': 'Ambil Cepat',
  };

  static const String reportReasonOther = 'lainnya';

  static const Map<String, String> reportReasonLabels = {
    'bahan_busuk': 'Bahan Busuk',
    'foto_tidak_sesuai': 'Foto Tidak Sesuai',
    'harga_tidak_sesuai': 'Harga Tidak Sesuai',
    'lapak_tutup': 'Lapak Tutup',
    reportReasonOther: 'Lainnya',
  };

  // Aturan bisnis bawaan

  /// Maksimal pesanan aktif (ready_pickup) per pembeli secara bersamaan.
  static const int maxActiveBuyerOrders = 5;

  /// Tombol perpanjangan +45 menit hanya aktif saat sisa waktu <= 15 menit.
  static const int extendWindowMinutes = 15;

  /// Panjang minimum kata sandi saat register / login.
  static const int minPasswordLength = 8;

  /// Jam operasional bawaan lapak jika penjual tidak mengisi saat daftar.
  static const String defaultPickupHours = '08:00-19:00 WITA';
}
