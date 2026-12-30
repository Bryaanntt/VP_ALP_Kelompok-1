import 'package:shared_preferences/shared_preferences.dart';

// Service khusus simpan, baca, dan hapus token login di penyimpanan lokal HP.
// Tidak ada logika bisnis di sini; aturan login/logout diatur di AuthRepository.
class TokenStorageService {
  static const String _tokenKey = 'panganlestari_auth_token';

  // Simpan token ke HP setelah login atau daftar
  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  // Ambil token yang tersimpan (null kalau belum login)
  Future<String?> readToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  // Hapus token dari HP saat logout atau sesi habis
  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }
}
