/// Class error standar untuk seluruh kegagalan komunikasi dengan API PanganLestari.
///
/// Format JSON error dari backend Laravel:
/// ```json
/// {
///   "status": "error",
///   "error_code": "VALIDATION_ERROR",
///   "message": "Pesan error yang ramah dibaca pengguna.",
///   "errors": { "phone": ["Nomor WhatsApp sudah terdaftar."] }
/// }
/// ```
/// Dengan membungkus error ke dalam satu class ini, semua ViewModel bisa
/// menangani pesan error dan error validasi form (HTTP 422) secara seragam.
class ApiException implements Exception {
  /// HTTP status code dari server (contoh: 400, 401, 403, 404, 409, 422, 429, 500).
  /// Bernilai null jika error terjadi sebelum mendapat respons (misal tidak ada internet).
  final int? statusCode;

  /// Kode bisnis dari backend (contoh: STORE_CLOSED, INSUFFICIENT_STOCK, UNAUTHENTICATED).
  final String errorCode;

  /// Pesan error utama yang siap ditampilkan ke pengguna di UI (SnackBar / Alert).
  final String message;

  /// Peta error per kolom input (khusus HTTP 422 VALIDATION_ERROR dari Laravel).
  final Map<String, List<String>> fieldErrors;

  const ApiException({
    this.statusCode,
    required this.errorCode,
    required this.message,
    this.fieldErrors = const {},
  });

  /// Mengubah JSON error dari server Laravel menjadi objek [ApiException].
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

  /// Helper cepat untuk membuat error jaringan (offline, timeout, server tidak aktif).
  factory ApiException.network(String message) {
    return ApiException(
      errorCode: 'NETWORK_ERROR',
      message: message,
    );
  }

  /// True jika token tidak valid / sesi berakhir (HTTP 401).
  bool get isUnauthorized =>
      statusCode == 401 || errorCode == 'UNAUTHENTICATED';

  /// True jika input form gagal validasi di server (HTTP 422).
  bool get isValidationError =>
      statusCode == 422 || errorCode == 'VALIDATION_ERROR';

  /// Mengambil pesan error pertama untuk satu field form tertentu.
  /// Contoh: `exception.getFieldError('phone')` -> `'Nomor WhatsApp sudah terdaftar.'`
  String? getFieldError(String fieldName) {
    final messages = fieldErrors[fieldName];
    if (messages == null || messages.isEmpty) return null;
    return messages.first;
  }

  @override
  String toString() => message;
}
