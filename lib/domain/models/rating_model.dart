/// Model satu ulasan Pembeli terhadap sebuah lapak.
///
/// Dipakai oleh 2 endpoint:
/// - #16 POST /orders/{id}/rating (saat pembeli selesai mengirim ulasan baru)
/// - #17 GET /stores/{id}/ratings (daftar ulasan publik pada halaman lapak)
///
/// Catatan null-safety sesuai API Spec hal. 44:
/// - [comment] opsional sehingga bisa null.
/// - [storeAverageRating] & [storeRatingCount] hanya dikirim pada response #16 (null di #17).
class RatingModel {
  final int id;
  final int orderId;
  final int storeId;
  final String buyerName;

  /// Nilai rating bintang 1 sampai 5.
  final int rating;

  /// Daftar tag pilihan pembeli (contoh: `['sesuai_foto', 'ambil_cepat']`).
  final List<String> tags;

  /// Komentar teks dari pembeli (opsional, maks. 300 karakter, boleh null).
  final String? comment;

  /// Ringkasan produk yang dibeli pada pesanan tersebut.
  final String itemsSummary;

  final DateTime createdAt;

  /// Rata-rata rating terbaru lapak setelah ulasan ini masuk (khusus response #16).
  final double? storeAverageRating;

  /// Total jumlah ulasan terbaru lapak setelah ulasan ini masuk (khusus response #16).
  final int? storeRatingCount;

  const RatingModel({
    required this.id,
    required this.orderId,
    required this.storeId,
    required this.buyerName,
    required this.rating,
    required this.tags,
    this.comment,
    required this.itemsSummary,
    required this.createdAt,
    this.storeAverageRating,
    this.storeRatingCount,
  });

  factory RatingModel.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'];
    final parsedTags = rawTags is List
        ? rawTags.map((tag) => tag.toString()).toList()
        : <String>[];

    return RatingModel(
      id: (json['id'] as num).toInt(),
      orderId: (json['order_id'] as num).toInt(),
      storeId: (json['store_id'] as num).toInt(),
      buyerName: (json['buyer_name'] as String?) ?? '',
      rating: (json['rating'] as num).toInt(),
      tags: parsedTags,
      comment: json['comment'] as String?,
      itemsSummary: (json['items_summary'] as String?) ?? '',
      createdAt: DateTime.parse(json['created_at'] as String),
      storeAverageRating: (json['store_average_rating'] as num?)?.toDouble(),
      storeRatingCount: (json['store_rating_count'] as num?)?.toInt(),
    );
  }
}

/// Model statistik ringkasan bintang & jumlah tag pada halaman Ulasan Lapak (#17).
class RatingSummaryModel {
  /// Nilai rata-rata bintang lapak (contoh: `4.8`).
  final double averageRating;

  /// Total jumlah ulasan masuk (contoh: `24`).
  final int ratingCount;

  /// Jumlah pemberi rating untuk tiap bintang: `{'5': 18, '4': 4, '3': 2, '2': 0, '1': 0}`.
  final Map<String, int> breakdown;

  /// Jumlah kemunculan masing-masing tag: `{'sesuai_foto': 18, 'layak_masak': 15, ...}`.
  final Map<String, int> tagCounts;

  const RatingSummaryModel({
    required this.averageRating,
    required this.ratingCount,
    required this.breakdown,
    required this.tagCounts,
  });

  factory RatingSummaryModel.fromJson(Map<String, dynamic> json) {
    return RatingSummaryModel(
      averageRating: (json['average_rating'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (json['rating_count'] as num?)?.toInt() ?? 0,
      breakdown: _parseIntMap(json['breakdown']),
      tagCounts: _parseIntMap(json['tag_counts']),
    );
  }

  static Map<String, int> _parseIntMap(dynamic raw) {
    if (raw is! Map<String, dynamic>) return const {};
    final result = <String, int>{};
    raw.forEach((key, value) {
      if (value is num) {
        result[key] = value.toInt();
      }
    });
    return result;
  }
}
