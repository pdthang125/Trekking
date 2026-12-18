# 📋 DANH SÁCH CÔNG VIỆC CHI TIẾT 3 THÀNH VIÊN (SPRINT 7 TUẦN)

> **Dự án:** TrekGuard AI — Capstone Project VKU  
> **Repository:** https://github.com/pdthang125/Trekking  
> **Thời gian:** 7 Tuần tăng tốc

---

## 👑 Danh sách việc Member 1 (Leader / Mobile Engine Architect)

### Tuần 1 — Kiến trúc & Nền tảng (✅ ĐÃ HOÀN THÀNH)
- [x] Khởi tạo Clean Architecture 3 lớp chuẩn Flutter
- [x] Cấu hình Drift SQLite 4 bảng (`FirstAidGuides`, `TrackPoints`, `OfflineWaypoints`, `SyncQueue`)
- [x] Cấu hình BLoC State Management & GoRouter 5 tab
- [x] Cấu hình Android Permissions (Foreground Service, GPS, Mic, Wakelock)
- [x] Đẩy mã nguồn lên GitHub (`main` & `develop`)

### Tuần 2 — Code Generation & Dart Tokenizer
- [ ] Chạy `dart run build_runner build --delete-conflicting-outputs` sinh Drift DB & DI
- [x] Đối chiếu tokenizer SentencePiece trong Dart với 100 câu tham chiếu Python
- [ ] Thiết lập biến môi trường `.env` kết nối Supabase Cloud

### Tuần 3 — ONNX và trợ lý AI
- [x] Nạp ONNX INT8, chạy suy luận offline và hiển thị hướng dẫn sau xác nhận
- [x] Tích hợp Groq song song với tra cứu trên máy và kiểm thử bằng phản hồi mô phỏng
- [ ] Kiểm tra Groq bằng tài khoản thật và đo thời gian phản hồi trên điện thoại
- [ ] Tích hợp Micro (Speech-to-Text) và Loa (Text-to-Speech đọc to hướng dẫn sơ cứu)

### Tuần 4 — Offline Map Tile Caching Engine
- [ ] Viết module tải và lưu cache gạch bản đồ OpenStreetMap vào bộ nhớ trong
- [ ] Xử lý tải gạch theo Bounding Box địa lý và xoá cache cũ khi vượt 500MB

### Tuần 5 — Background GPS & Thuật toán lọc nhiễu
- [ ] Cấu hình Foreground Service định vị liên tục khi tắt màn hình
- [ ] Viết bộ lọc nhiễu GPS (Kalman/Distance filter) giảm trôi toạ độ và tiết kiệm pin

### Tuần 6 — Hardware SOS & Auto Sync
- [ ] Điều khiển đèn Flash nháy mã Morse SOS (`... --- ...`) và còi hú cứu nạn
- [ ] Kiểm thử `SyncService` tự động đồng bộ toạ độ lên Supabase khi phát hiện sóng 4G

### Tuần 7 — Release & Tổng duyệt
- [ ] Đóng gói Release APK signed qua Fastlane
- [ ] Nghiệm thu toàn bộ tính năng trong chế độ máy bay (100% Airplane Mode)
- [ ] Hoàn thiện báo cáo kỹ thuật và chủ trì buổi thuyết trình bảo vệ Capstone

---

## 🧠 Danh sách việc Member 2 (AI & Backend Specialist)

### Tuần 1–2 — Dataset & Model Training
- [ ] Clone repo: `git clone https://github.com/pdthang125/Trekking.git`
- [x] Chuẩn bị [pipeline local](ai_pipeline/QUY_TRINH_TAO_MODEL_LOCAL.mod) và dữ liệu 78 nhãn
- [x] Xuất model E5 INT8, từ vựng SentencePiece và các chỉ mục
- [ ] Tăng số câu mẫu sau lọc trùng và rà soát nội dung y tế
### Tuần 3–4 — Supabase PostGIS & Elevation API
- [ ] Khởi tạo Supabase Cloud, chạy `docs/supabase/schema.sql` bật PostGIS
- [ ] Cấu hình Row Level Security (RLS) bảo mật dữ liệu cá nhân
- [ ] Viết hàm gọi Open-Elevation API / OpenTopography lấy độ cao địa hình
- [x] Tích hợp cẩm nang 36 hướng dẫn sơ cứu

### Tuần 5–6 — Benchmark AI & Báo cáo
- [ ] Đo đạc độ trễ suy luận AI trên máy Android thật (Latency < 150ms)
- [ ] Tinh chỉnh cấu hình nhận diện giọng nói tiếng Việt
- [ ] Stress test database Supabase khi nhận hàng loạt toạ độ GPS
- [x] Viết báo cáo quy trình tạo và kiểm thử model local

### Tuần 7 — Phản biện Hội đồng
- [ ] Chuẩn bị bảng số liệu so sánh mô hình gốc vs bản quantize INT8 để phản biện

---

## 🎨 Danh sách việc Member 3 (UI/UX & Offline Maps)

### Tuần 1–2 — Figma & Navigation UI
- [ ] Clone repo: `git clone https://github.com/pdthang125/Trekking.git`
- [ ] Tạo Figma project — design system chuẩn Material 3 High Contrast (nút tối thiểu 48x48dp)
- [ ] Wireframe 5 màn hình chính, share link Figma vào `README.md`
- [ ] Cải thiện `navigation_page.dart`: Nút căn giữa GPS, chọn lớp bản đồ
- [ ] Tích hợp Widget la bàn số xoay theo cảm biến máy (`compass_widget.dart`)

### Tuần 3–4 — Waypoint & Altitude Chart
- [ ] Popup tạo Waypoint: Nhập tên, chọn icon (💧 Nguồn nước, ⛺ Cắm trại, ⚠️ Nguy hiểm) kèm chụp ảnh
- [ ] Tuỳ biến hiển thị Marker sinh động trên bản đồ
- [ ] Dùng `fl_chart` vẽ biểu đồ trắc diện độ cao trong `trail_page.dart`
- [ ] Hiển thị thẻ tóm tắt: Độ cao cực đại (Max Peak), độ dốc trung bình, tổng leo dốc

### Tuần 5–6 — Màn hình SOS & Poster VKU
- [ ] Giao diện SOS khẩn cấp: Giữ nút 3 giây có vòng tròn đếm ngược
- [ ] Hoạt ảnh (Animations) minh hoạ từng bước xử lý vết thương trong `first_aid_detail_page.dart`
- [ ] Tinh chỉnh giao diện Dark Mode chuẩn OLED, thêm Shimmer loading skeleton
- [ ] Thiết kế Slide thuyết trình chuyên nghiệp và Poster A0 chuẩn nhận diện VKU

### Tuần 7 — Trình chiếu & Demo Sản phẩm
- [ ] Nạp bản APK Release vào điện thoại thật
- [ ] Cầm máy điều khiển thao tác trực tiếp kịch bản Demo mượt mà trong buổi bảo vệ

---

## 🌿 Quy tắc làm việc trên Git
```bash
git checkout develop
git pull origin develop
git checkout -b feature/ten-tinh-nang
# Làm việc & commit theo chuẩn:
git commit -m "feat(module): nội dung tính năng"
git push origin feature/ten-tinh-nang
# Tạo Pull Request vào nhánh develop để Leader review
```
