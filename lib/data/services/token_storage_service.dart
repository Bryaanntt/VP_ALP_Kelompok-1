import 'package:shared_preferences/shared_preferences.dart';

/// Service murni penyimpan Bearer Token di memori lokal HP memakai `shared_preferences`.
///
/// Tugas layer Service hanya mengantar/menyimpan data mentah tanpa logika bisnis.
/// Pengecekan apakah user sedang login, validasi sesi, atau logout tetap menjadi
/// tanggung jawab layer Repository (`AuthRepository`).
class TokenStorageService {
  static const String _tokenKey = 'panganlestari_auth_token';

  /// Menyimpan teks token ke penyimpanan lokal perangkat.
  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  /// Membaca teks token yang tersimpan (mengembalikan null jika belum ada).
  Future<String?> readToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  /// Menghapus token dari penyimpanan lokal perangkat.
  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }
}
