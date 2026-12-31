import '../../core/constants/app_constants.dart';
import '../../core/errors/api_exception.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../data/repositories/auth_repository.dart';
import '../models/user_model.dart';

// UseCase perantara AuthViewModel <-> AuthRepository beserta validasi input akun & profil.
class AuthUseCase {
  final AuthRepository authRepository;

  const AuthUseCase({required this.authRepository});

  UserModel? get currentUser => authRepository.currentUser;

  void setSessionExpiredListener(void Function() listener) {
    authRepository.onSessionExpired = listener;
  }

  void clearSessionExpiredListener(void Function() listener) {
    if (authRepository.onSessionExpired == listener) {
      authRepository.onSessionExpired = null;
    }
  }

  // Cek sesi tersimpan saat aplikasi baru dibuka
  Future<UserModel?> restoreSession() => authRepository.restoreSession();

  // Ambil profil terbaru user aktif
  Future<UserModel> getProfile() => authRepository.getProfile();

  // Logout dan bersihkan sesi lokal
  Future<void> logout() => authRepository.logout();

  // Validasi dan normalisasi data login sebelum dikirim ke repository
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

    return authRepository.login(
      phone: normalizedPhone,
      password: password,
    );
  }

  // Validasi akun baru (pembeli atau penjual + data lapak Makassar) sebelum register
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

    String? validatedStoreName;
    String? validatedAddress;
    String? validatedDistrict;
    String? validatedPickupHours;
    String? validatedMapsUrl;

    // Khusus penjual, data lapak dan kecamatan Makassar wajib valid
    if (role == AppConstants.roleSeller) {
      validatedStoreName = storeName?.trim() ?? '';
      validatedAddress = address?.trim() ?? '';
      validatedDistrict = AppValidators.matchMakassarDistrict(district);

      if (validatedStoreName.isEmpty || validatedAddress.isEmpty) {
        throw const ApiException(
          statusCode: 422,
          errorCode: 'VALIDATION_ERROR',
          message: 'Nama lapak dan alamat wajib diisi untuk akun penjual.',
        );
      }
      if (validatedDistrict == null) {
        throw const ApiException(
          statusCode: 422,
          errorCode: 'VALIDATION_ERROR',
          message: 'Pilih kecamatan Makassar yang valid.',
        );
      }

      if (pickupHours != null && pickupHours.trim().isNotEmpty) {
        validatedPickupHours = pickupHours.trim();
      }
      if (mapsUrl != null && mapsUrl.trim().isNotEmpty) {
        validatedMapsUrl = mapsUrl.trim();
      }
    }

    return authRepository.register(
      name: trimmedName,
      phone: normalizedPhone,
      password: password,
      role: role,
      storeName: validatedStoreName,
      address: validatedAddress,
      district: validatedDistrict,
      pickupHours: validatedPickupHours,
      mapsUrl: validatedMapsUrl,
    );
  }

  // Validasi minimal 1 field berubah dan normalisasi nomor WA sebelum update profil
  Future<UserModel> updateProfile({
    String? name,
    String? phone,
  }) async {
    String? validatedName;
    String? validatedPhone;

    if (name != null && name.trim().isNotEmpty) {
      validatedName = name.trim();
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
      validatedPhone = normalizedPhone;
    }

    if (validatedName == null && validatedPhone == null) {
      throw const ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Minimal ubah nama atau nomor WhatsApp.',
      );
    }

    return authRepository.updateProfile(
      name: validatedName,
      phone: validatedPhone,
    );
  }
}

