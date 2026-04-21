import 'dart:io';
import 'package:dio/dio.dart';
import '../config/app_config.dart';

class CloudinaryService {
  final Dio _dio = Dio();

  Future<String> uploadImage(
    File imageFile, {
    void Function(double progress)? onProgress,
  }) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        imageFile.path,
        filename: 'product_${DateTime.now().millisecondsSinceEpoch}.jpg',
      ),
      'upload_preset': AppConfig.cloudinaryUploadPreset,
    });

    final response = await _dio.post(
      AppConfig.cloudinaryUploadUrl,
      data: formData,
      onSendProgress: (sent, total) {
        if (total > 0 && onProgress != null) {
          onProgress(sent / total);
        }
      },
    );

    final data = response.data as Map<String, dynamic>;
    return data['secure_url'] as String;
  }
}
