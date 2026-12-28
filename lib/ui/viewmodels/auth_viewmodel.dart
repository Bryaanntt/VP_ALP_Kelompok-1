import 'package:flutter/foundation.dart';

import '../../core/errors/api_exception.dart';
import '../../data/repositories/auth_repository.dart';
import '../../domain/models/user_model.dart';

/// ViewModel autentikasi dan sesi akun aktif (Single Source of Truth sesi di layer UI).
///
/// Data [currentUser] selalu dibaca langsung dari [AuthRepository] agar tidak ada dua
/// salinan user yang berbeda di memori. View cukup memanggil fungsi di class ini dan
/// mendengarkan perubahan lewat `Provider` / `Consumer`.
class AuthViewModel extends ChangeNotifier {
  final AuthRepository authRepository;

  bool _isInitializing = true;
  bool _isLoading = false;
  String? _errorMessage;
  Map<String, List<String>> _fieldErrors = const {};

  AuthViewModel({required this.authRepository}) {
    // Jika token kedaluwarsa (HTTP 401) di fitur mana pun, layar otomatis kembali ke status belum login.
    authRepository.onSessionExpired = _handleSessionExpired;
  }

  /// Data pengguna yang sedang login (null jika belum masuk).
  UserModel? get currentUser => authRepository.currentUser;

  /// True jika pengguna sudah login.
  bool get isLoggedIn => currentUser != null;

  /// True jika akun yang sedang login adalah Pembeli.
  bool get isBuyer => currentUser?.isBuyer ?? false;

  /// True jika akun yang sedang login adalah Mitra Penjual.
  bool get isSeller => currentUser?.isSeller ?? false;

  /// True saat aplikasi baru dibuka dan sedang mengecek token tersimpan di HP.
  bool get isInitializing => _isInitializing;

  /// True saat proses login, register, update profil, atau logout sedang berjalan.
  bool get isLoading => _isLoading;

  /// Pesan error terakhir untuk ditampilkan di UI (null jika tidak ada error).
  String? get errorMessage => _errorMessage;

  /// Mengambil pesan error validasi pertama untuk field form tertentu (misal `'phone'`, `'password'`).
  String? getFieldError(String fieldName) {
    final messages = _fieldErrors[fieldName];
    if (messages == null || messages.isEmpty) return null;
    return messages.first;
  }

  /// Mengecek apakah sesi login sebelumnya masih aktif saat aplikasi pertama kali dibuka.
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

  /// Login dengan nomor WhatsApp dan kata sandi. Mengembalikan true jika berhasil.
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

  /// Daftar akun baru sebagai Pembeli atau Mitra Penjual. Mengembalikan true jika berhasil.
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

  /// Memuat ulang profil terbaru dari server (cocok untuk pull-to-refresh di halaman Profil).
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

  /// Memperbarui nama dan/atau nomor WhatsApp akun yang sedang login.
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

  /// Keluar dari akun dan membersihkan sesi lokal.
  Future<void> logout() async {
    _isLoading = true;
    _clearErrorState();
    notifyListeners();

    try {
      await authRepository.logout();
    } catch (_) {
      // Sesi lokal tetap dibersihkan oleh AuthRepository meskipun server tidak terjangkau.
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Memberi tahu seluruh UI yang mendengarkan [AuthViewModel] bahwa cache user di
  /// [AuthRepository] baru saja diperbarui (misal data lapak atau dampak hemat pangan).
  void syncFromRepository() {
    notifyListeners();
  }

  /// Menghapus pesan error saat pengguna mulai mengetik ulang di form.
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
