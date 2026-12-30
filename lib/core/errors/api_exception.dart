// Class pembungkus error dari server atau jaringan supaya semua ViewModel tangkap error yang sama.
class ApiException implements Exception {
  final int? statusCode; // Misal 400, 401, 404, 422, 500 (null kalau offline/timeout)
  final String errorCode; // Kode error dari server, misal STORE_CLOSED atau VALIDATION_ERROR
  final String message; // Pesan yang langsung bisa ditampilkan ke pengguna
  final Map<String, List<String>> fieldErrors; // Error spesifik per kolom form (HTTP 422)

  const ApiException({
    this.statusCode,
    required this.errorCode,
    required this.message,
    this.fieldErrors = const {},
  });

  // Ubah Map JSON error dari server jadi objek ApiException
  factory ApiException.fromJson(
    Map<String, dynamic> json, {
    int? statusCode,
  }) {
    final parsedFieldErrors = <String, List<String>>{};
    final rawErrors = json['errors'];

    if (rawErrors is Map<String, dynamic>) {
      rawErrors.forEach((key, value) {
        if (value is List) {
          parsedFieldErrors[key] = value.map((item) => item.toString()).toList();
        }
      });
    }

    return ApiException(
      statusCode: statusCode,
      errorCode: (json['error_code'] as String?) ?? 'UNKNOWN_ERROR',
      message: (json['message'] as String?) ??
          'Terjadi kesalahan saat memproses permintaan.',
      fieldErrors: parsedFieldErrors,
    );
  }

  // Dipakai saat gagal jaringan (offline, timeout, atau server mati)
  factory ApiException.network(String message) {
    return ApiException(
      errorCode: 'NETWORK_ERROR',
      message: message,
    );
  }

  // Cek apakah token ditolak / sesi habis (HTTP 401)
  bool get isUnauthorized =>
      statusCode == 401 || errorCode == 'UNAUTHENTICATED';

  // Ambil pesan error pertama untuk 1 kolom form, misal getFieldError('phone')
  String? getFieldError(String fieldName) {
    final messages = fieldErrors[fieldName];
    if (messages == null || messages.isEmpty) return null;
    return messages.first;
  }

  @override
  String toString() => message;
}
