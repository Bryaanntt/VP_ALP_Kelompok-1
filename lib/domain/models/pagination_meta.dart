/// Model informasi halaman (paginasi) yang selalu dikirim server pada endpoint daftar.
///
/// Dipakai oleh 4 endpoint daftar:
/// - #7  GET /products (katalog produk)
/// - #12 GET /orders (daftar pesanan pembeli)
/// - #17 GET /stores/{id}/ratings (daftar ulasan lapak)
/// - #19 GET /seller/orders (daftar pesanan penjual)
class PaginationMeta {
  /// Nomor halaman yang sedang dibuka saat ini (mulai dari 1).
  final int currentPage;

  /// Nomor halaman paling terakhir yang tersedia di server.
  final int lastPage;

  /// Jumlah maksimal data yang dikirim per halaman (bawaan 10, maks 50).
  final int perPage;

  /// Total seluruh data yang cocok dengan filter di server.
  final int total;

  const PaginationMeta({
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  /// Mengubah JSON `"meta"` dari server menjadi objek [PaginationMeta].
  factory PaginationMeta.fromJson(Map<String, dynamic> json) {
    return PaginationMeta(
      currentPage: (json['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (json['last_page'] as num?)?.toInt() ?? 1,
      perPage: (json['per_page'] as num?)?.toInt() ?? 10,
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }

  /// True jika masih ada halaman selanjutnya untuk dimuat (dipakai untuk tombol "Muat lagi" / scroll).
  bool get hasNextPage => currentPage < lastPage;
}
