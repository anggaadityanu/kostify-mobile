class ApiConfig {
  static const String baseUrl = 'https://stencil-cause-hypnotize.ngrok-free.dev';
  static const String graphqlUrl = '$baseUrl/graphql';

  // Header agar ngrok tidak menampilkan halaman peringatan untuk gambar
  static const Map<String, String> imageHeaders = {
    'ngrok-skip-browser-warning': 'true',
  };

  /// Mengubah path file dari API (mis. tenant-documents/ktp/x.png) menjadi URL lengkap
  static String? fileUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http')) return path;
    return '$baseUrl/media/$path';
  }
}