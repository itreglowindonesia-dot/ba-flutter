/// Referensi `{ id, name }` yang berulang di banyak response
/// (distributor, outlet, province, city, brand, product, dll).
class NamedRef {
  final int id;
  final String name;

  const NamedRef({required this.id, required this.name});

  factory NamedRef.fromJson(Map<String, dynamic> json) => NamedRef(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '-',
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  static NamedRef? fromJsonOrNull(Object? json) =>
      json is Map<String, dynamic> ? NamedRef.fromJson(json) : null;

  // Kesetaraan berdasarkan id agar aman dipakai sebagai value Dropdown
  // (termasuk prefill dari instance berbeda saat edit).
  @override
  bool operator ==(Object other) => other is NamedRef && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
