# RoomEase - Tích hợp Cloudinary cho ảnh phòng

## Những gì đã thay đổi

- Thay upload ảnh phòng từ Firebase Storage sang Cloudinary Unsigned Upload API.
- Giữ nguyên `RoomModel.imageUrls` và trường `imageUrls` trong Firestore.
- Không xóa hoặc sửa URL ảnh cũ đang lưu trong Firestore. Ảnh cũ từ Firebase Storage vẫn được giữ nguyên trong danh sách ảnh.
- Giữ nguyên File Picker, giới hạn tối đa 10 ảnh/phòng, giới hạn 10 MB/ảnh, định dạng JPG/JPEG/PNG/WEBP.
- Không sử dụng API Key hoặc API Secret trong ứng dụng Flutter.
- Thêm dependency `http: ^1.6.0`; bỏ dependency `firebase_storage` vì không còn file Dart nào dùng nó.

## 1. Tạo cấu hình Cloudinary

1. Đăng nhập Cloudinary và mở đúng Product Environment của ứng dụng.
2. Ghi lại `Cloud name`.
3. Mở Settings -> Upload -> Upload presets.
4. Tạo preset:
   - Preset name: `roomease_rooms` (hoặc tên khác, nhưng phải trùng với cấu hình Flutter).
   - Signing Mode: `Unsigned`.
   - Asset folder: `roomease/rooms`.
   - Allowed formats: `jpg,jpeg,png,webp`.
   - Bật `Disallow public_id` nếu tùy chọn này có trong giao diện.
5. Lưu preset.

Lưu ý bảo mật:
- Unsigned preset được gọi trực tiếp từ ứng dụng và tên preset có thể xem được trong mã nguồn. Chỉ dùng preset riêng cho ảnh phòng, giới hạn định dạng và không dùng preset này cho tài liệu riêng tư.
- Cloudinary không cung cấp giới hạn kích thước tệp theo từng unsigned preset. RoomEase kiểm tra 10 MB ở phía ứng dụng; đây là kiểm tra phía client và không thay thế được giới hạn phía máy chủ.
- Không đưa API Secret hoặc API Key vào Flutter.
- URL ảnh Cloudinary là URL phân phối ảnh; không tải lên giấy tờ tùy thân, hồ sơ cá nhân hoặc ảnh nhạy cảm.

## 2. Điền Cloud Name trong Flutter

Mở:

`lib/core/config/cloudinary_config.dart`

Sửa:

```dart
static const String cloudName = 'YOUR_CLOUD_NAME';
static const String roomUploadPreset = 'roomease_rooms';
```

Thay `YOUR_CLOUD_NAME` bằng Cloud name trên Dashboard.
Nếu bạn đặt tên preset khác, sửa `roomUploadPreset` đúng với tên đó.

Không điền API Secret.

## 3. Cài dependency và chạy

Mở PowerShell tại thư mục project:

```powershell
flutter pub get
flutter run -d chrome
```

Nếu chạy web-server:

```powershell
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8080
```

## 4. Kiểm thử

1. Đăng nhập bằng tài khoản Owner.
2. Mở Quản lý phòng -> Thêm phòng mới.
3. Chọn một ảnh JPG/PNG/WEBP nhỏ hơn 10 MB.
4. Lưu phòng.
5. Mở Firestore -> `rooms` -> document phòng vừa tạo.
6. Kiểm tra trường `imageUrls`: phần tử mới phải bắt đầu bằng `https://res.cloudinary.com/`.
7. Mở lại chỉnh sửa phòng: ảnh cũ vẫn xuất hiện; thêm ảnh mới và lưu lại.
8. Xóa một ảnh khỏi danh sách trong form chỉ loại URL khỏi `imageUrls`, không xóa asset trên Cloudinary. Đây cũng là cách xử lý an toàn để không vô tình xóa ảnh dùng ở nơi khác.

## 5. Dữ liệu ảnh cũ

Không cần migration. Các URL Firebase Storage cũ vẫn nằm trong `imageUrls` và không bị thay đổi. Khi sửa phòng, RoomEase giữ lại các URL cũ trừ khi người dùng chủ động bấm nút xóa ảnh trong form.

## 6. Kiểm tra lỗi upload

Nếu Cloudinary từ chối ảnh, RoomEase sẽ hiển thị thông báo trả về từ Cloudinary. Kiểm tra:
- Cloud name đúng với Product Environment đã tạo preset.
- Preset tồn tại và Signing Mode là Unsigned.
- Đúng chính tả tên preset.
- Định dạng ảnh nằm trong allowed formats.
- Tài khoản Cloudinary đã xác minh email và đang hoạt động.
