/// Cấu hình Cloudinary dùng cho upload ảnh phòng.
///
/// Chỉ điền Cloud Name và tên Unsigned Upload Preset.
/// KHÔNG thêm API Secret hoặc API Key vào ứng dụng Flutter.
class CloudinaryConfig {
  CloudinaryConfig._();

  static const String cloudName = 'gugdidnk';
  static const String roomUploadPreset = 'roomease_room';
}
