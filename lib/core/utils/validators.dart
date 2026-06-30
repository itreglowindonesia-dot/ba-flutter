/// Validator form reusable (mengembalikan pesan error atau null bila valid).
class Validators {
  Validators._();

  static String? required(String? value, {String field = 'Field ini'}) {
    if (value == null || value.trim().isEmpty) return '$field wajib diisi.';
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email wajib diisi.';
    final re = RegExp(r'^[\w.\-+]+@([\w\-]+\.)+[\w\-]{2,}$');
    if (!re.hasMatch(value.trim())) return 'Format email tidak valid.';
    return null;
  }

  static String? password(String? value, {int min = 6}) {
    if (value == null || value.isEmpty) return 'Password wajib diisi.';
    if (value.length < min) return 'Password minimal $min karakter.';
    return null;
  }

  static String? minLength(String? value, int min, {String field = 'Field ini'}) {
    if (value == null || value.trim().length < min) {
      return '$field minimal $min karakter.';
    }
    return null;
  }
}
