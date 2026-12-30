// Nilai tetap & aturan aplikasi yang dipakai di banyak tempat (biar tidak rawan salah ketik).
class AppConstants {
  AppConstants._();

  // Role akun (1 akun cuma punya 1 role permanen)
  static const String roleBuyer = 'buyer';
  static const String roleSeller = 'seller';
  static const String roleAdmin = 'admin';

  // Daftar 15 kecamatan Kota Makassar untuk dropdown daftar penjual, filter katalog, & edit lapak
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

  // 3 satuan berat yang diperbolehkan saat penjual input produk
  static const List<String> productUnits = [
    '250 gr',
    '500 gr',
    '1 kg',
  ];

  // Status & pilihan urutkan katalog produk
  static const String productStatusAvailable = 'available';
  static const String productStatusSoldOut = 'sold_out';

  static const Map<String, String> productSortLabels = {
    'newest': 'Terbaru',
    'cheapest': 'Termurah',
    'highest_discount': 'Diskon Terbesar',
    'highest_rating': 'Rating Tertinggi',
  };

  // Status pesanan & metode bayar di lapak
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

  // Pilihan tag saat pembeli kasih rating
  static const Map<String, String> ratingTagLabels = {
    'sesuai_foto': 'Sesuai Foto',
    'layak_masak': 'Layak Masak',
    'penjual_ramah': 'Penjual Ramah',
    'ambil_cepat': 'Ambil Cepat',
  };

  // Alasan laporan kendala (kalau pilih 'lainnya', deskripsi wajib diisi)
  static const String reportReasonOther = 'lainnya';

  static const Map<String, String> reportReasonLabels = {
    'bahan_busuk': 'Bahan Busuk',
    'foto_tidak_sesuai': 'Foto Tidak Sesuai',
    'harga_tidak_sesuai': 'Harga Tidak Sesuai',
    'lapak_tutup': 'Lapak Tutup',
    reportReasonOther: 'Lainnya',
  };

  // Status laporan di halaman Admin
  static const String reportStatusPending = 'pending';
  static const String reportStatusReviewed = 'reviewed';
  static const String reportStatusResolved = 'resolved';

  static const Map<String, String> reportStatusLabels = {
    reportStatusPending: 'Menunggu Tinjauan',
    reportStatusReviewed: 'Sedang Ditinjau',
    reportStatusResolved: 'Selesai',
  };

  // Batas aturan aplikasi
  static const int maxActiveBuyerOrders = 5; // Maksimal pesanan aktif pembeli
  static const int extendWindowMinutes = 15; // Tombol +45 mnt aktif saat sisa <= 15 mnt
  static const int minPasswordLength = 8; // Minimal panjang sandi
  static const String defaultPickupHours = '08:00-19:00 WITA';
  static const int maxPhotoSizeBytes = 2 * 1024 * 1024; // Batas upload foto max 2 MB
}
