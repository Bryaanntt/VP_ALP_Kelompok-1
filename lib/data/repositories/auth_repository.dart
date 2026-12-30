import '../../core/constants/api_endpoints.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/api_exception.dart';
import '../../core/utils/formatters.dart';
import '../../domain/models/buyer_impact_model.dart';
import '../../domain/models/store_model.dart';
import '../../domain/models/user_model.dart';
import '../services/api_client.dart';
import '../services/token_storage_service.dart';

// Repository untuk urusan akun, profil, dan sesi login (SSOT user & token).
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

  // #1 Daftar akun baru (pembeli atau penjual) lalu langsung simpan token & user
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
    final trimmedName = name.trim();
    final normalizedPhone = AppFormatters.normalizePhoneTo62(phone);

    if (trimmedName.isEmpty) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Nama lengkap wajib diisi.',
      );
    }
    if (normalizedPhone.length < 10) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Nomor WhatsApp tidak valid.',
      );
    }
    if (password.length < AppConstants.minPasswordLength) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Kata sandi minimal ${AppConstants.minPasswordLength} karakter.',
      );
    }
    if (role != AppConstants.roleBuyer && role != AppConstants.roleSeller) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Role akun harus buyer atau seller.',
      );
    }

    final body = <String, dynamic>{
      'name': trimmedName,
      'phone': normalizedPhone,
      'password': password,
      'role': role,
    };

    // Kalau daftar sebagai penjual, nama lapak, alamat, & kecamatan wajib ada
    if (role == AppConstants.roleSeller) {
      final trimmedStoreName = storeName?.trim() ?? '';
      final trimmedAddress = address?.trim() ?? '';
      final validDistrict = _matchValidDistrict(district);

      if (trimmedStoreName.isEmpty || trimmedAddress.isEmpty) {
        throw const ApiException(
          statusCode: 422,
          errorCode: 'VALIDATION_ERROR',
          message: 'Nama lapak dan alamat wajib diisi untuk akun penjual.',
        );
      }
      if (validDistrict == null) {
        throw const ApiException(
          statusCode: 422,
          errorCode: 'VALIDATION_ERROR',
          message: 'Pilih kecamatan Makassar yang valid.',
        );
      }

      body['store_name'] = trimmedStoreName;
      body['address'] = trimmedAddress;
      body['district'] = validDistrict;

      if (pickupHours != null && pickupHours.trim().isNotEmpty) {
        body['pickup_hours'] = pickupHours.trim();
      }
      if (mapsUrl != null && mapsUrl.trim().isNotEmpty) {
        body['maps_url'] = mapsUrl.trim();
      }
    }

    final response = await apiClient.post(ApiEndpoints.register, body: body);
    return _saveAuthResponse(response);
  }

  // #2 Login pakai nomor WA & kata sandi
  Future<UserModel> login({
    required String phone,
    required String password,
  }) async {
    final normalizedPhone = AppFormatters.normalizePhoneTo62(phone);

    if (normalizedPhone.length < 10) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Nomor WhatsApp tidak valid.',
      );
    }
    if (password.length < AppConstants.minPasswordLength) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Kata sandi minimal ${AppConstants.minPasswordLength} karakter.',
      );
    }

    final response = await apiClient.post(
      ApiEndpoints.login,
      body: {
        'phone': normalizedPhone,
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

    if (name != null && name.trim().isNotEmpty) {
      body['name'] = name.trim();
    }
    if (phone != null && phone.trim().isNotEmpty) {
      final normalizedPhone = AppFormatters.normalizePhoneTo62(phone);
      if (normalizedPhone.length < 10) {
        throw const ApiException(
          statusCode: 422,
          errorCode: 'VALIDATION_ERROR',
          message: 'Nomor WhatsApp tidak valid.',
        );
      }
      body['phone'] = normalizedPhone;
    }

    if (body.isEmpty) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Minimal ubah nama atau nomor WhatsApp.',
      );
    }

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

  // Cocokkan nama kecamatan input ke 15 kecamatan Makassar (tidak peduli huruf besar/kecil)
  String? _matchValidDistrict(String? input) {
    if (input == null || input.trim().isEmpty) return null;
    final lower = input.trim().toLowerCase();
    for (final district in AppConstants.makassarDistricts) {
      if (district.toLowerCase() == lower) {
        return district;
      }
    }
    return null;
  }
}
