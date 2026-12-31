import '../../core/constants/api_endpoints.dart';
import '../../core/errors/api_exception.dart';
import '../../domain/models/buyer_impact_model.dart';
import '../../domain/models/store_model.dart';
import '../../domain/models/user_model.dart';
import '../services/api_client.dart';
import '../services/token_storage_service.dart';

// Repository murni untuk data akun, profil, dan sesi login (SSOT user & token).
// Validasi input (nomor WA, sandi, kecamatan) dilakukan di AuthUseCase.
class AuthRepository {
  final ApiClient apiClient;
  final TokenStorageService tokenStorage;

  UserModel? _currentUser;

  // Dipakai AuthViewModel supaya layar langsung tahu kalau sesi tiba-tiba habis (401)
  void Function()? onSessionExpired;

  AuthRepository({
    required this.apiClient,
    required this.tokenStorage,
    this.onSessionExpired,
  });

  // Data user aktif terakhir yang disimpan di memori
  UserModel? get currentUser => _currentUser;

  // Jalur terpusat untuk semua request yang butuh token login.
  // Otomatis baca token dari HP dan hapus sesi lokal kalau server balas 401.
  Future<T> runAuthenticated<T>(
    Future<T> Function(String token) action,
  ) async {
    final token = await tokenStorage.readToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        statusCode: 401,
        errorCode: 'UNAUTHENTICATED',
        message: 'Sesi login tidak ditemukan. Silakan masuk terlebih dahulu.',
      );
    }

    try {
      return await action(token);
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        await _clearLocalSession(notifyExpired: true);
      }
      rethrow;
    }
  }

  // Update data lapak di cache user aktif (dipanggil dari SellerRepository)
  void syncLocalStore(StoreModel updatedStore) {
    if (_currentUser == null || !_currentUser!.isSeller) return;
    _currentUser = _currentUser!.copyWith(store: updatedStore);
  }

  // Update angka dampak hemat di cache user aktif (dipanggil dari BuyerOrderRepository)
  void syncLocalBuyerImpact(BuyerImpactModel updatedImpact) {
    if (_currentUser == null || !_currentUser!.isBuyer) return;
    _currentUser = _currentUser!.copyWith(impact: updatedImpact);
  }

  // #1 Daftar akun baru lalu langsung simpan token & user
  Future<UserModel> register({
    required String name,
    required String phone,
    required String password,
    required String role,
    String? storeName,
    String? address,
    String? district,
    String? pickupHours,
    String? mapsUrl,
  }) async {
    final body = <String, dynamic>{
      'name': name,
      'phone': phone,
      'password': password,
      'role': role,
    };

    if (storeName != null) body['store_name'] = storeName;
    if (address != null) body['address'] = address;
    if (district != null) body['district'] = district;
    if (pickupHours != null) body['pickup_hours'] = pickupHours;
    if (mapsUrl != null) body['maps_url'] = mapsUrl;

    final response = await apiClient.post(ApiEndpoints.register, body: body);
    return _saveAuthResponse(response);
  }

  // #2 Login pakai nomor WA & kata sandi
  Future<UserModel> login({
    required String phone,
    required String password,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.login,
      body: {
        'phone': phone,
        'password': password,
      },
    );

    return _saveAuthResponse(response);
  }

  // #3 Logout dari server dan hapus token yang tersimpan di HP
  Future<void> logout() async {
    final token = await tokenStorage.readToken();
    try {
      if (token != null && token.isNotEmpty) {
        await apiClient.post(ApiEndpoints.logout, authToken: token);
      }
    } finally {
      // Tetap bersihkan sesi di HP walaupun request logout ke server gagal
      await _clearLocalSession(notifyExpired: false);
    }
  }

  // #4 Ambil data profil terbaru dari server
  Future<UserModel> getProfile() async {
    final response = await runAuthenticated(
      (token) => apiClient.get(ApiEndpoints.me, authToken: token),
    );

    final user = UserModel.fromJson(response['data'] as Map<String, dynamic>);
    _currentUser = user;
    return user;
  }

  // Cek apakah ada token tersimpan saat aplikasi baru dibuka (auto-login)
  Future<UserModel?> restoreSession() async {
    final token = await tokenStorage.readToken();
    if (token == null || token.isEmpty) {
      _currentUser = null;
      return null;
    }

    try {
      return await getProfile();
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        return null;
      }
      rethrow;
    }
  }

  // #5 Ubah nama dan/atau nomor WA akun aktif
  Future<UserModel> updateProfile({
    String? name,
    String? phone,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (phone != null) body['phone'] = phone;

    final response = await runAuthenticated(
      (token) => apiClient.patch(
        ApiEndpoints.updateProfile,
        body: body,
        authToken: token,
      ),
    );

    final updatedUser =
        UserModel.fromJson(response['data'] as Map<String, dynamic>);
    _currentUser = updatedUser;
    return updatedUser;
  }

  Future<UserModel> _saveAuthResponse(Map<String, dynamic> response) async {
    final data = response['data'] as Map<String, dynamic>;
    final token = data['token'] as String;
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

    await tokenStorage.saveToken(token);
    _currentUser = user;
    return user;
  }

  Future<void> _clearLocalSession({required bool notifyExpired}) async {
    await tokenStorage.clearToken();
    _currentUser = null;
    if (notifyExpired) {
      onSessionExpired?.call();
    }
  }
}
