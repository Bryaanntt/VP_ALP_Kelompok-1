import 'package:flutter/foundation.dart';

import '../../core/errors/api_exception.dart';
import '../../data/repositories/auth_repository.dart';
import '../../domain/models/user_model.dart';

// ViewModel sesi login & profil user aktif.
// currentUser dibaca langsung dari AuthRepository biar tetap 1 sumber data (SSOT).
class AuthViewModel extends ChangeNotifier {
  final AuthRepository authRepository;

  bool _isInitializing = true;
  bool _isLoading = false;
  String? _errorMessage;
  Map<String, List<String>> _fieldErrors = const {};

  AuthViewModel({required this.authRepository}) {
    // Kalau token ditolak (401) di fitur mana pun, UI otomatis balik ke halaman login
    authRepository.onSessionExpired = _handleSessionExpired;
  }

  UserModel? get currentUser => authRepository.currentUser;
  bool get isLoggedIn => currentUser != null;
  bool get isBuyer => currentUser?.isBuyer ?? false;
  bool get isSeller => currentUser?.isSeller ?? false;
  bool get isAdmin => currentUser?.isAdmin ?? false;

  bool get isInitializing => _isInitializing;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Ambil error validasi per kolom form (contoh: getFieldError('phone'))
  String? getFieldError(String fieldName) {
    final messages = _fieldErrors[fieldName];
    if (messages == null || messages.isEmpty) return null;
    return messages.first;
  }

  // Dipanggil sekali saat aplikasi baru dibuka (splash) untuk cek sesi sebelumnya
  Future<void> checkSession() async {
    _isInitializing = true;
    _clearErrorState();
    notifyListeners();

    try {
      await authRepository.restoreSession();
    } on ApiException catch (error) {
      _setErrorFromException(error);
    } catch (_) {
      _errorMessage = 'Gagal memeriksa sesi login.';
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  // Login pakai nomor WA & kata sandi
  Future<bool> login({
    required String phone,
    required String password,
  }) async {
    _isLoading = true;
    _clearErrorState();
    notifyListeners();

    try {
      await authRepository.login(phone: phone, password: password);
      return true;
    } on ApiException catch (error) {
      _setErrorFromException(error);
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat masuk. Silakan coba lagi.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Daftar akun baru (pembeli atau penjual)
  Future<bool> register({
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
    _isLoading = true;
    _clearErrorState();
    notifyListeners();

    try {
      await authRepository.register(
        name: name,
        phone: phone,
        password: password,
        role: role,
        storeName: storeName,
        address: address,
        district: district,
        pickupHours: pickupHours,
        mapsUrl: mapsUrl,
      );
      return true;
    } on ApiException catch (error) {
      _setErrorFromException(error);
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat mendaftar. Silakan coba lagi.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Muat ulang profil terbaru dari server (untuk pull-to-refresh di halaman Profil)
  Future<bool> refreshProfile() async {
    _isLoading = true;
    _clearErrorState();
    notifyListeners();

    try {
      await authRepository.getProfile();
      return true;
    } on ApiException catch (error) {
      _setErrorFromException(error);
      return false;
    } catch (_) {
      _errorMessage = 'Gagal memuat profil terbaru.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Ubah nama atau nomor WA profil aktif
  Future<bool> updateProfile({
    String? name,
    String? phone,
  }) async {
    _isLoading = true;
    _clearErrorState();
    notifyListeners();

    try {
      await authRepository.updateProfile(name: name, phone: phone);
      return true;
    } on ApiException catch (error) {
      _setErrorFromException(error);
      return false;
    } catch (_) {
      _errorMessage = 'Gagal memperbarui profil.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Keluar dari akun dan bersihkan token
  Future<void> logout() async {
    _isLoading = true;
    _clearErrorState();
    notifyListeners();

    try {
      await authRepository.logout();
    } catch (_) {
      // Sesi lokal tetap dibersihkan walaupun server sedang tidak bisa dihubungi
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Dipanggil ViewModel lain saat data lapak / impact di AuthRepository berubah supaya UI ikut update
  void syncFromRepository() {
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null && _fieldErrors.isEmpty) return;
    _clearErrorState();
    notifyListeners();
  }

  void _handleSessionExpired() {
    _errorMessage = 'Sesi Anda telah berakhir. Silakan masuk kembali.';
    _fieldErrors = const {};
    notifyListeners();
  }

  void _setErrorFromException(ApiException error) {
    _errorMessage = error.message;
    _fieldErrors = error.fieldErrors;
  }

  void _clearErrorState() {
    _errorMessage = null;
    _fieldErrors = const {};
  }

  @override
  void dispose() {
    if (authRepository.onSessionExpired == _handleSessionExpired) {
      authRepository.onSessionExpired = null;
    }
    super.dispose();
  }
}
