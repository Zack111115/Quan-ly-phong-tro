import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'package:roomease/core/config/cloudinary_config.dart';

/// Dịch vụ upload ảnh phòng lên Cloudinary bằng Unsigned Upload Preset.
///
/// API Secret không được sử dụng hoặc lưu trong ứng dụng Flutter.
class CloudinaryService {
  CloudinaryService._();

  static Future<String> uploadRoomImage({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final cloudName = CloudinaryConfig.cloudName.trim();
    final uploadPreset = CloudinaryConfig.roomUploadPreset.trim();

    if (cloudName.isEmpty ||
        cloudName == 'YOUR_CLOUD_NAME' ||
        uploadPreset.isEmpty ||
        uploadPreset == 'YOUR_UPLOAD_PRESET') {
      throw Exception(
        'Bạn chưa cấu hình Cloudinary. Hãy điền cloudName và roomUploadPreset '
        'trong lib/core/config/cloudinary_config.dart.',
      );
    }

    if (bytes.isEmpty) {
      throw Exception('Ảnh được chọn không có dữ liệu.');
    }

    final uri = Uri.https(
      'api.cloudinary.com',
      '/v1_1/$cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: fileName,
        ),
      );

    late final http.StreamedResponse streamedResponse;
    try {
      streamedResponse = await request.send().timeout(
        const Duration(seconds: 90),
      );
    } on TimeoutException {
      throw Exception(
        'Tải ảnh lên Cloudinary quá thời gian chờ. '
        'Hãy kiểm tra kết nối Internet và thử lại.',
      );
    } on http.ClientException catch (error) {
      throw Exception('Không thể kết nối Cloudinary: ${error.message}');
    }

    final responseBody = await streamedResponse.stream.bytesToString();

    Map<String, dynamic> responseData = <String, dynamic>{};
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is Map<String, dynamic>) {
        responseData = decoded;
      }
    } on FormatException {
      throw Exception(
        'Cloudinary trả về phản hồi không hợp lệ '
        '(HTTP ${streamedResponse.statusCode}).',
      );
    }

    if (streamedResponse.statusCode < 200 ||
        streamedResponse.statusCode >= 300) {
      final errorData = responseData['error'];
      final message = errorData is Map
          ? errorData['message']?.toString()
          : null;

      throw Exception(
        message == null || message.isEmpty
            ? 'Cloudinary không thể tải ảnh (HTTP ${streamedResponse.statusCode}).'
            : 'Cloudinary: $message',
      );
    }

    final secureUrl = responseData['secure_url']?.toString();

    if (secureUrl == null ||
        secureUrl.isEmpty ||
        !secureUrl.startsWith('https://')) {
      throw Exception(
        'Cloudinary tải ảnh nhưng không trả về secure_url hợp lệ.',
      );
    }

    return secureUrl;
  }
}
