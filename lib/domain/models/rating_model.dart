// Data 1 ulasan bintang dan komentar Pembeli untuk lapak (#16 & #17).
class RatingModel {
  final int id;
  final int orderId;
  final int storeId;
  final String buyerName;
  final int rating; // Bintang 1 - 5
  final List<String> tags;
  final String? comment; // Opsional
  final String itemsSummary;
  final DateTime createdAt;
  final double? storeAverageRating; // Hanya dikirim saat baru submit rating (#16)
  final int? storeRatingCount; // Hanya dikirim saat baru submit rating (#16)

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

// Ringkasan sebaran bintang (5..1) dan jumlah tiap tag pada halaman Ulasan Lapak (#17).
class RatingSummaryModel {
  final double averageRating;
  final int ratingCount;
  final Map<String, int> breakdown; // Misal {'5': 18, '4': 4, '3': 2, '2': 0, '1': 0}
  final Map<String, int> tagCounts; // Misal {'sesuai_foto': 18, 'ambil_cepat': 9}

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
