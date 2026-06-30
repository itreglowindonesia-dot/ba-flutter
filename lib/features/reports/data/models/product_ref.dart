/// Produk dengan HET (Harga Eceran Tertinggi) untuk dropdown item laporan.
class ProductRef {
  final int id;
  final String name;
  final double het;

  const ProductRef({required this.id, required this.name, this.het = 0});

  factory ProductRef.fromJson(Map<String, dynamic> json) => ProductRef(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '-',
        // HET bisa berupa num atau string (Laravel sering kirim desimal sbg string);
        // coba beberapa key umum.
        het: _toDouble(json['het'] ?? json['price'] ?? json['harga']),
      );

  /// Parse angka dari dynamic (num atau string) dengan aman.
  static double _toDouble(Object? v) {
    if (v is num) return v.toDouble();
    if (v is String) {
      return double.tryParse(v) ??
          double.tryParse(v.replaceAll(RegExp(r'[^0-9]'), '')) ??
          0;
    }
    return 0;
  }

  // Kesetaraan berdasarkan id agar aman dipakai sebagai value Dropdown.
  @override
  bool operator ==(Object other) => other is ProductRef && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
