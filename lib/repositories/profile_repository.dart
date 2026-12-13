import 'package:http/http.dart' as http;
import '../services/api_client.dart';

class ProfileRepository {
  static Future<Map<String, dynamic>> save({
    required Map<String, String> fields,
    String? ktpPath,
    String? kkPath,
  }) async {
    final files = <http.MultipartFile>[];
    if (ktpPath != null) {
      files.add(await http.MultipartFile.fromPath('ktp_file', ktpPath));
    }
    if (kkPath != null) {
      files.add(await http.MultipartFile.fromPath('kk_file', kkPath));
    }
    final res = await ApiClient.multipart('/profile', fields: fields, files: files);
    return res as Map<String, dynamic>;
  }
}