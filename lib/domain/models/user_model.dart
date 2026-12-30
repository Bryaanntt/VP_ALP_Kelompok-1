import '../../core/constants/app_constants.dart';
import 'buyer_impact_model.dart';
import 'store_model.dart';

// Data akun user yang sedang login (buyer, seller, atau admin).
class UserModel {
  final int id;
  final String name;
  final String phone;
  final String role;
  final StoreModel? store; // Terisi hanya kalau role = seller
  final BuyerImpactModel? impact; // Terisi hanya kalau role = buyer

  const UserModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    this.store,
    this.impact,
  });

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

  bool get isBuyer => role == AppConstants.roleBuyer;
  bool get isSeller => role == AppConstants.roleSeller;
  bool get isAdmin => role == AppConstants.roleAdmin;

  // Buat salinan user baru saat profil, lapak, atau impact diperbarui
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
