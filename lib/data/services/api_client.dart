import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/errors/api_exception.dart';

// Service pengantar request HTTP ke server (GET, POST, PATCH, DELETE, dan upload foto multipart).
// Tidak ada validasi bisnis atau aturan sesi di sini — semua pengecekan dilakukan di Repository.
class ApiClient {
  final http.Client _httpClient;

  ApiClient({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  // Kirim GET (bisa tambah queryParams & authToken kalau butuh login)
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

  // Kirim POST dengan body JSON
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

  // Kirim PATCH dengan body JSON (ubah sebagian data)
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

  // Kirim DELETE untuk hapus data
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

  // Kirim POST multipart untuk request yang ikut upload file foto
  Future<Map<String, dynamic>> postMultipart(
    String endpoint, {
    required Map<String, String> fields,
    Map<String, List<String>>? listFields,
    Map<String, String>? filePaths,
    String? authToken,
  }) async {
    final uri = _buildUri(endpoint);
    final request = http.MultipartRequest('POST', uri);

    // Content-Type tidak diset manual biar boundary multipart dibuat otomatis oleh http
    final headers = _buildHeaders(
      authToken: authToken,
      includeJsonContentType: false,
    );
    request.headers.addAll(headers);
    request.fields.addAll(fields);

    // Kirim field array sebagai key[0], key[1], dst. karena Map tidak bisa punya key kembar
    if (listFields != null) {
      listFields.forEach((key, values) {
        for (int i = 0; i < values.length; i++) {
          request.fields['$key[$i]'] = values[i];
        }
      });
    }

    // Lampirkan file foto dari path lokal HP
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

  void close() {
    _httpClient.close();
  }

  // Gabungkan baseUrl + endpoint + query parameter yang tidak kosong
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

  // Siapkan header standar: Accept wajib selalu ada, Bearer & Content-Type sesuai kebutuhan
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

  // Jalankan request dan tangkap error jaringan/timeout jadi ApiException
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

  // Ubah teks JSON dari server jadi Map; kalau status bukan 2xx, lempar ApiException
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
