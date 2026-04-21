class AppConfig {
  static const String baseUrl = 'http://localhost:3000';
  static const String aiServiceUrl = 'http://localhost:8000';

  // Cloudinary — replace with your own values
  static const String cloudinaryCloudName = 'YOUR_CLOUD_NAME';
  static const String cloudinaryUploadPreset = 'YOUR_UPLOAD_PRESET';
  static String get cloudinaryUploadUrl =>
      'https://api.cloudinary.com/v1_1/$cloudinaryCloudName/image/upload';

  // API timeouts
  static const int connectTimeout = 15000;
  static const int receiveTimeout = 30000;
}
