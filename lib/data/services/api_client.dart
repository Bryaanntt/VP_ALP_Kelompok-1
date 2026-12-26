import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/errors/api_exception.dart';

/// Service murni pengantar komunikasi HTTP ke server API PanganLestari.
///
/// Sesuai pemisahan tanggung jawab (Service vs Repository):
/// - Class ini TIDAK berisi logika bisnis, TIDAK memvalidasi ukuran/isi data,
///   dan TIDAK mengelola penyimpanan token atau status logout.
/// - Tugasnya hanya mengantar request (`GET`, `POST`, `PATCH`, `DELETE`, `multipart`),
///   memasang header HTTP standar, lalu mengembalikan JSON mentah atau melempar [ApiException].
/// - Semua pengecekan aturan data, baca/hapus token, dan parsing ke Model dilakukan di Repository.
class ApiClient {
  final http.Client _httpClient;

  ApiClient({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  /// Mengantar request `GET` ke [endpoint] beserta query parameter & token opsional.
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, dynamic>? queryParams,
    String? authToken,
  }) async {
    final uri = _buildUri(endpoint, queryParams);
    final headers = _buildHeaders(
      authToken: authToken,
      includeJsonContentType: false,
    );

    return _sendAndHandle(() {
      return _httpClient
          .get(uri, headers: headers)
          .timeout(AppConfig.requestTimeout);
    });
  }

  /// Mengantar request `POST` dengan body JSON (opsional) ke [endpoint].
  Future<Map<String, dynamic>> post(
    String endpoint, {
    Map<String, dynamic>? body,
    String? authToken,
  }) async {
    final uri = _buildUri(endpoint);
    final headers = _buildHeaders(
      authToken: authToken,
      includeJsonContentType: body != null,
    );

    return _sendAndHandle(() {
      return _httpClient
          .post(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(AppConfig.requestTimeout);
    });
  }

  /// Mengantar request `PATCH` dengan body JSON (opsional) ke [endpoint].
  Future<Map<String, dynamic>> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    String? authToken,
  }) async {
    final uri = _buildUri(endpoint);
    final headers = _buildHeaders(
      authToken: authToken,
      includeJsonContentType: body != null,
    );

    return _sendAndHandle(() {
      return _httpClient
          .patch(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(AppConfig.requestTimeout);
    });
  }

  /// Mengantar request `DELETE` ke [endpoint].
  Future<Map<String, dynamic>> delete(
    String endpoint, {
    String? authToken,
  }) async {
    final uri = _buildUri(endpoint);
    final headers = _buildHeaders(
      authToken: authToken,
      includeJsonContentType: false,
    );

    return _sendAndHandle(() {
      return _httpClient
          .delete(uri, headers: headers)
          .timeout(AppConfig.requestTimeout);
    });
  }

  /// Mengantar request `POST` berformat `multipart/form-data` untuk upload foto.
  ///
  /// Catatan teknis transportasi HTTP:
  /// - [listFields] mengirim array seperti `category_ids` sebagai `category_ids[0]`, `category_ids[1]`, dst.
  /// - [filePaths] memetakan nama field form-data (misal `'photo'`) ke path file lokal.
  /// - Pengecekan keberadaan & ukuran foto (maks. 2 MB) dilakukan di Repository sebelum memanggil ini.
  Future<Map<String, dynamic>> postMultipart(
    String endpoint, {
    required Map<String, String> fields,
    Map<String, List<String>>? listFields,
    Map<String, String>? filePaths,
    String? authToken,
  }) async {
    final uri = _buildUri(endpoint);
    final request = http.MultipartRequest('POST', uri);

    // Content-Type tidak diset manual pada multipart agar boundary dibuat otomatis oleh package http.
    final headers = _buildHeaders(
      authToken: authToken,
      includeJsonContentType: false,
    );
    request.headers.addAll(headers);
    request.fields.addAll(fields);

    if (listFields != null) {
      listFields.forEach((key, values) {
        for (int i = 0; i < values.length; i++) {
          request.fields['$key[$i]'] = values[i];
        }
      });
    }

    if (filePaths != null) {
      for (final entry in filePaths.entries) {
        request.files.add(
          await http.MultipartFile.fromPath(entry.key, entry.value),
        );
      }
    }

    return _sendAndHandle(() async {
      final streamedResponse =
          await _httpClient.send(request).timeout(AppConfig.requestTimeout);
      return http.Response.fromStream(streamedResponse);
    });
  }

  /// Menutup HTTP client ketika tidak lagi digunakan.
  void close() {
    _httpClient.close();
  }

  /// Menggabungkan Base URL + [endpoint] + query parameter yang tidak kosong.
  Uri _buildUri(String endpoint, [Map<String, dynamic>? queryParams]) {
    final baseUri = Uri.parse('${AppConfig.baseUrl}$endpoint');

    if (queryParams == null || queryParams.isEmpty) {
      return baseUri;
    }

    final cleanedParams = <String, String>{};
    queryParams.forEach((key, value) {
      if (value != null && value.toString().trim().isNotEmpty) {
        cleanedParams[key] = value.toString();
      }
    });

    if (cleanedParams.isEmpty) return baseUri;
    return baseUri.replace(queryParameters: cleanedParams);
  }

  /// Menyusun header wajib `Accept: application/json`, plus `Authorization` & `Content-Type` jika perlu.
  Map<String, String> _buildHeaders({
    String? authToken,
    required bool includeJsonContentType,
  }) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };

    if (includeJsonContentType) {
      headers['Content-Type'] = 'application/json';
    }

    if (authToken != null && authToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $authToken';
    }

    return headers;
  }

  /// Menjalankan pengiriman HTTP dan mengubah error jaringan / status non-2xx menjadi [ApiException].
  Future<Map<String, dynamic>> _sendAndHandle(
    Future<http.Response> Function() requestAction,
  ) async {
    try {
      final response = await requestAction();
      return _decodeResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException.network(
        'Waktu koneksi ke server habis. Periksa jaringan atau server Anda.',
      );
    } on SocketException {
      throw ApiException.network(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
    } on http.ClientException {
      throw ApiException.network(
        'Koneksi ke server terputus. Silakan coba lagi.',
      );
    } on FormatException {
      throw ApiException.network(
        'Format jawaban dari server tidak valid.',
      );
    }
  }

  /// Mengubah body JSON respons server menjadi `Map`, atau melempar [ApiException] jika status bukan 2xx.
  Map<String, dynamic> _decodeResponse(http.Response response) {
    final Map<String, dynamic> decoded = response.body.isNotEmpty
        ? (jsonDecode(response.body) as Map<String, dynamic>)
        : <String, dynamic>{};

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    throw ApiException.fromJson(decoded, statusCode: response.statusCode);
  }
}
