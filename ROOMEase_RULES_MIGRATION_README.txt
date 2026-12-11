ROOMEASE - BẢN CHỈNH SỬA QUYỀN TRUY CẬP VÀ LIÊN KẾT TENANT

TRƯỜNG DỮ LIỆU MỚI
- tenantIds: ID document trong collection tenants (giữ nguyên cách dùng hiện tại).
- tenantUserIds: Firebase Auth UID của các tài khoản Tenant đã được liên kết.

THỨ TỰ TRIỂN KHAI AN TOÀN
1. Sao lưu dữ liệu Firestore trước khi chạy migration.
2. Giải nén project mới vào một thư mục riêng để kiểm tra; không ghi đè project cũ ngay.
3. Tạo Service Account key cho đúng Firebase project roomease-app-dd116 tại Firebase Console > Project settings > Service accounts. Lưu file JSON ở ngoài thư mục project, ví dụ D:\FirebaseKeys\roomease-admin.json. Tuyệt đối không gửi file này cho người khác và không commit lên GitHub.
4. Mở PowerShell tại thư mục scripts của project mới:
   npm install
   $env:GOOGLE_APPLICATION_CREDENTIALS="D:\FirebaseKeys\roomease-admin.json"
   node .\migrate_tenant_user_ids.js
5. Kiểm tra log migration; các liên kết Tenant không hợp lệ sẽ được cảnh báo và không được đưa vào tenantUserIds.
6. Mở Firebase Console > Firestore Database > Rules, thay toàn bộ Rules bằng firestore.rules mới rồi Publish. Hoặc từ thư mục project chạy: firebase deploy --only firestore:rules
7. Mở project mới, chạy:
   flutter pub get
   flutter analyze
   flutter run -d chrome
8. Kiểm thử Owner tạo hợp đồng; Tenant xem hợp đồng, hóa đơn, thanh toán; Tenant gửi thanh toán; Owner xác nhận/từ chối; Owner chấm dứt hợp đồng.

LƯU Ý QUAN TRỌNG
- Phải chạy migration trước khi Tenant dùng bản code mới và trước khi publish Rules mới, nếu Firestore đang có hợp đồng/hóa đơn/thanh toán cũ.
- Script dùng Firebase Admin SDK, có quyền quản trị toàn bộ Firestore. Chỉ chạy trên máy đáng tin cậy với Service Account đúng project. Không đưa JSON Service Account vào Flutter, Git hoặc file ZIP chia sẻ.
- Script chỉ bổ sung tenantUserIds cho contracts, invoices và payments; không xóa hoặc sửa tenantIds.
- Rules không cho xóa cứng Tenant, Contract, Invoice và Payment để giữ lịch sử nghiệp vụ. Dùng trạng thái inactive/terminated/cancelled/rejected.
- Property chỉ xóa khi occupiedRooms=0 và totalRooms=0. Nếu dự án đang dùng totalRooms như số phòng cấu hình cố định, cần dọn các phòng và đồng bộ totalRooms trước khi xóa.
- Đây là bản chỉnh sửa theo code và Rules trong ZIP bạn gửi. Trước khi đưa vào sử dụng thật, cần chạy Firebase Emulator/Rules tests và flutter analyze trên máy có Flutter SDK. Bản này chưa được thực thi kiểm thử tích hợp trên Firebase project của bạn.
