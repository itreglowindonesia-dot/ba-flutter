/// Helper parsing angka dari JSON yang nilainya bisa `num` ATAU `String`
/// (Laravel sering mengirim desimal sebagai string, mis. `"10000.00"`).
double asDouble(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) {
    return double.tryParse(v) ??
        double.tryParse(v.replaceAll(RegExp(r'[^0-9.]'), '')) ??
        0;
  }
  return 0;
}

int asInt(Object? v) {
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? asDouble(v).toInt();
  return 0;
}
