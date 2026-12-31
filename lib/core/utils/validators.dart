import 'dart:io';

import '../constants/app_constants.dart';
import '../errors/api_exception.dart';

// Fungsi bantu validasi input yang dipakai ulang di beberapa UseCase.
class AppValidators {
  AppValidators._();

  // Cocokkan input kecamatan ke 15 kecamatan Makassar (tidak peduli huruf besar/kecil)
  static String? matchMakassarDistrict(String? input) {
    if (input == null || input.trim().isEmpty) return null;
    final lower = input.trim().toLowerCase();
    for (final district in AppConstants.makassarDistricts) {
      if (district.toLowerCase() == lower) {
        return district;
      }
    }
    return null;
  }

  // Pastikan file foto ada di HP dan ukurannya maksimal 2 MB
  static Future<void> validatePhotoFile(
    String filePath, {
    required String fieldLabel,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'File $fieldLabel tidak ditemukan di perangkat.',
      );
    }

    final sizeBytes = await file.length();
    if (sizeBytes > AppConstants.maxPhotoSizeBytes) {
      throw ApiException(
        statusCode: 422,
        errorCode: 'VALIDATION_ERROR',
        message: 'Ukuran $fieldLabel melebihi batas maksimal 2 MB.',
      );
    }
  }
}

