import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';

import 'package:roomease/firebase_options.dart';
import 'package:roomease/app/room_ease_app.dart';

Future<void> main() async {
  // Đảm bảo Flutter đã khởi tạo trước khi gọi Firebase.
  WidgetsFlutterBinding.ensureInitialized();

  // Khởi tạo Firebase theo cấu hình của nền tảng hiện tại.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Chạy ứng dụng RoomEase sau khi Firebase khởi tạo thành công.
  runApp(const RoomEaseApp());
}
