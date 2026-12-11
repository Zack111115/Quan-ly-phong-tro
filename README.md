# RoomEase

Ứng dụng quản lý phòng trọ (Chủ trọ, Người thuê, Quản trị viên) xây dựng bằng Flutter, Firebase Auth / Cloud Firestore và Cloudinary.

## Yêu cầu môi trường

- Flutter SDK (hỗ trợ Dart SDK `^3.14.0` trở lên)
- Android Studio + Android SDK (hoặc Google Chrome / Windows Desktop)
- Git

## Hướng dẫn cài đặt và chạy cho thành viên mới (`git clone` về là chạy được ngay)

Repository này đã bao gồm sẵn cấu hình kết nối tới Firebase project `roomease-4628d` ([lib/firebase_options.dart](lib/firebase_options.dart), [android/app/google-services.json](android/app/google-services.json)) và Cloudinary unsigned upload preset ([lib/core/config/cloudinary_config.dart](lib/core/config/cloudinary_config.dart)). Nếu nhóm dùng chung dữ liệu, bạn không cần tạo lại tài khoản Firebase hay Cloudinary mới.

1. Clone repository về máy:
   ```bash
   git clone https://github.com/Zack111115/Quan-ly-phong-tro.git
   cd Quan-ly-phong-tro
   ```
2. Tải thư viện Flutter (lệnh này cũng tự tạo file `android/local.properties` theo máy của bạn):
   ```bash
   flutter pub get
   ```
3. Mở Android Emulator (hoặc chọn thiết bị Chrome / Windows) và chạy app:
   ```bash
   flutter run
   ```

## Lưu ý khi làm việc nhóm

- Nên để GitHub repository ở chế độ **Private** và mời thành viên vào bằng **Settings -> Collaborators**.
- **Không** commit các file chứa khóa bí mật lên Git (`android/local.properties`, `*.jks`, `key.properties`, file Service Account `*-adminsdk*.json`, `.env`).
- Nếu cần tách sang Firebase / Cloudinary riêng của cá nhân, hãy chạy `flutterfire configure` và cập nhật lại `cloudName` + `roomUploadPreset` trong `lib/core/config/cloudinary_config.dart` trên nhánh riêng của bạn.
- Khi thay đổi `firestore.rules`, người quản trị Firebase project cần chạy:
  ```bash
  firebase deploy --only firestore:rules
  ```
