class Validators {
  static String? requiredField(String? v, String label) {
    if (v == null || v.trim().isEmpty) return '$label wajib diisi.';
    return null;
  }

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email wajib diisi.';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());
    if (!ok) return 'Format email tidak valid.';
    return null;
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Password wajib diisi.';
    if (v.length < 8) return 'Password minimal 8 karakter.';
    if (!RegExp(r'[a-z]').hasMatch(v) || !RegExp(r'[A-Z]').hasMatch(v)) {
      return 'Password harus mengandung huruf besar dan huruf kecil.';
    }
    if (!RegExp(r'\d').hasMatch(v)) return 'Password harus mengandung angka.';
    return null;
  }

  static String? nik(String? v) {
    if (v == null || v.trim().isEmpty) return 'NIK wajib diisi.';
    if (!RegExp(r'^\d{16}$').hasMatch(v.trim())) return 'NIK harus 16 digit.';
    return null;
  }

  static String? phone(String? v, [String label = 'No. HP']) {
    if (v == null || v.trim().isEmpty) return '$label wajib diisi.';
    if (v.trim().length < 10) return '$label minimal 10 digit.';
    return null;
  }
}