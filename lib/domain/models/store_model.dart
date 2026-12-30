// Data profil lapak milik Mitra Penjual.
class StoreModel {
  final int id;
  final String storeName;
  final String address;
  final String district;
  final String phone;
  final String pickupHours;
  final String? mapsUrl; // Opsional, boleh kosong
  final bool isOpen; // true = lapak buka, false = tutup sementara
  final double averageRating;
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

  // Salin data lapak dengan hanya mengganti field yang berubah (misal saat toggle buka/tutup)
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
