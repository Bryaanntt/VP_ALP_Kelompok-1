import '../../core/constants/app_constants.dart';
import 'buyer_impact_model.dart';
import 'store_model.dart';

/// Model akun pengguna yang sedang login (Pembeli atau Mitra Penjual).
///
/// Aturan bisnis API: 1 akun = 1 role permanen (`buyer` atau `seller`), tidak bisa switch role.
/// Catatan null-safety sesuai API Spec hal. 43:
/// - [store] bernilai null jika akun ini Pembeli (`role == 'buyer'`).
/// - [impact] bernilai null jika akun ini Penjual (`role == 'seller'`).
class UserModel {
  final int id;
  final String name;

  /// Nomor WhatsApp akun dalam format baku `628xxxxxxxxxx`.
  final String phone;

  /// Role permanen akun: `'buyer'` atau `'seller'`.
  final String role;

  /// Data lapak milik penjual (null jika akun pembeli).
  final StoreModel? store;

  /// Data dampak penyelamatan pangan milik pembeli (null jika akun penjual).
  final BuyerImpactModel? impact;

  const UserModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    this.store,
    this.impact,
  });

  /// Mengubah JSON user dari endpoint #1 (register), #2 (login), #4 (me), dan #5 (update profile).
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      role: (json['role'] as String?) ?? AppConstants.roleBuyer,
      store: json['store'] is Map<String, dynamic>
          ? StoreModel.fromJson(json['store'] as Map<String, dynamic>)
          : null,
      impact: json['impact'] is Map<String, dynamic>
          ? BuyerImpactModel.fromJson(json['impact'] as Map<String, dynamic>)
          : null,
    );
  }

  /// Helper agar UI & ViewModel mudah mengecek apakah akun ini Pembeli.
  bool get isBuyer => role == AppConstants.roleBuyer;

  /// Helper agar UI & ViewModel mudah mengecek apakah akun ini Mitra Penjual.
  bool get isSeller => role == AppConstants.roleSeller;

  /// Membuat salinan baru [UserModel] saat nama, nomor WA, data lapak, atau impact diperbarui.
  UserModel copyWith({
    String? name,
    String? phone,
    StoreModel? store,
    BuyerImpactModel? impact,
  }) {
    return UserModel(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      role: role,
      store: store ?? this.store,
      impact: impact ?? this.impact,
    );
  }
}
