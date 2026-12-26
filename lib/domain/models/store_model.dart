/// Model profil lapak milik Mitra Penjual.
///
/// Dipakai oleh banyak endpoint (#1, #4, #7, #8, #13, #17, #22, #23, #24).
/// Catatan null-safety sesuai API Spec hal. 43:
/// - [mapsUrl] bertipe nullable (`String?`) karena opsional saat daftar/edit lapak.
/// - Khusus endpoint #17 (`GET /stores/{id}/ratings`), server hanya mengirim 3 field
///   (`id`, `store_name`, `address`), sehingga field lain diberi nilai bawaan aman agar tidak error.
class StoreModel {
  final int id;

  /// Nama lapak penjual (contoh: `"Lapak Daeng Rani"`).
  final String storeName;

  /// Alamat lengkap lokasi lapak.
  final String address;

  /// Kecamatan lapak (salah satu dari 15 kecamatan baku Makassar).
  final String district;

  /// Nomor WhatsApp lapak dalam format `628xxx`.
  final String phone;

  /// Jam operasional pengambilan di lapak (contoh: `"08:00-19:00 WITA"`).
  final String pickupHours;

  /// Tautan Google Maps lapak (boleh null jika penjual tidak mengisi).
  final String? mapsUrl;

  /// Status buka/tutup lapak saat ini (`true` = buka, `false` = tutup sementara).
  final bool isOpen;

  /// Rata-rata rating bintang lapak (skala 0.0 sampai 5.0).
  final double averageRating;

  /// Jumlah total ulasan yang pernah diberikan pembeli ke lapak ini.
  final int ratingCount;

  const StoreModel({
    required this.id,
    required this.storeName,
    required this.address,
    required this.district,
    required this.phone,
    required this.pickupHours,
    this.mapsUrl,
    required this.isOpen,
    required this.averageRating,
    required this.ratingCount,
  });

  /// Mengubah JSON `"store"` dari server menjadi objek [StoreModel].
  factory StoreModel.fromJson(Map<String, dynamic> json) {
    return StoreModel(
      id: (json['id'] as num).toInt(),
      storeName: (json['store_name'] as String?) ?? '',
      address: (json['address'] as String?) ?? '',
      district: (json['district'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      pickupHours: (json['pickup_hours'] as String?) ?? '',
      mapsUrl: json['maps_url'] as String?,
      isOpen: (json['is_open'] as bool?) ?? true,
      averageRating: (json['average_rating'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (json['rating_count'] as num?)?.toInt() ?? 0,
    );
  }

  /// Membuat salinan baru [StoreModel] dengan hanya mengganti field yang berubah.
  StoreModel copyWith({
    String? storeName,
    String? address,
    String? district,
    String? phone,
    String? pickupHours,
    String? mapsUrl,
    bool? isOpen,
    double? averageRating,
    int? ratingCount,
  }) {
    return StoreModel(
      id: id,
      storeName: storeName ?? this.storeName,
      address: address ?? this.address,
      district: district ?? this.district,
      phone: phone ?? this.phone,
      pickupHours: pickupHours ?? this.pickupHours,
      mapsUrl: mapsUrl ?? this.mapsUrl,
      isOpen: isOpen ?? this.isOpen,
      averageRating: averageRating ?? this.averageRating,
      ratingCount: ratingCount ?? this.ratingCount,
    );
  }
}
