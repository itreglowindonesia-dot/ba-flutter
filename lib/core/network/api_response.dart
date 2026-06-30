/// Metadata pagination dari envelope list.
class ApiMeta {
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  const ApiMeta({
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  bool get hasMore => currentPage < lastPage;

  factory ApiMeta.fromJson(Map<String, dynamic> json) {
    int parse(dynamic v) => v is int ? v : int.tryParse('$v') ?? 0;
    return ApiMeta(
      currentPage: parse(json['current_page']),
      lastPage: parse(json['last_page']),
      perPage: parse(json['per_page']),
      total: parse(json['total']),
    );
  }
}

/// Wrapper generic untuk envelope response API.
///
/// Sukses objek: `{ success, message?, data: {...} }`
/// Sukses list:  `{ success, data: [...], meta: {...} }`
class ApiResponse<T> {
  final bool success;
  final String? message;
  final T? data;
  final ApiMeta? meta;

  const ApiResponse({
    required this.success,
    this.message,
    this.data,
    this.meta,
  });

  /// Parse envelope dengan `data` berupa objek tunggal.
  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object? data) fromData,
  ) {
    return ApiResponse<T>(
      success: json['success'] == true,
      message: json['message'] as String?,
      data: json['data'] == null ? null : fromData(json['data']),
      meta: json['meta'] is Map<String, dynamic>
          ? ApiMeta.fromJson(json['meta'] as Map<String, dynamic>)
          : null,
    );
  }

  /// Parse envelope dengan `data` berupa list.
  factory ApiResponse.listFromJson(
    Map<String, dynamic> json,
    T Function(List<dynamic> data) fromList,
  ) {
    final raw = json['data'];
    return ApiResponse<T>(
      success: json['success'] == true,
      message: json['message'] as String?,
      data: raw is List ? fromList(raw) : fromList(const []),
      meta: json['meta'] is Map<String, dynamic>
          ? ApiMeta.fromJson(json['meta'] as Map<String, dynamic>)
          : null,
    );
  }
}
