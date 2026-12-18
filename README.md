# 🏔️ TrekGuard AI

> **Hệ thống hỗ trợ Trekking tích hợp AI On-Device sơ cứu khẩn cấp và định vị bản đồ ngoại tuyến**  
> Đồ án Capstone — VKU · Học phần: Phát triển ứng dụng di động đa nền tảng

[![CI/CD](https://github.com/your-org/trekguard_ai/actions/workflows/ci.yml/badge.svg)](https://github.com/your-org/trekguard_ai/actions)
[![Flutter](https://img.shields.io/badge/Flutter-3.47-blue)](https://flutter.dev)
[![License](https://img.shields.io/badge/License-MIT-green)](LICENSE)

---

## ✨ Tính năng chính

| Tính năng | Mô tả | Online/Offline |
|-----------|-------|----------------|
| 🏥 **AI Sơ cứu On-Device** | Xác nhận triệu chứng, tra cứu 36 hướng dẫn (ONNX INT8) | ✅ **100% Offline** |
| 🗺️ **Bản đồ offline** | OpenStreetMap tile caching + GPS tracking | ✅ **100% Offline** |
| 📈 **Đồ thị độ cao** | Altitude Profile từ GPS tracklog | ✅ **100% Offline** |
| 🤖 **Trợ lý AI** | Chat với Groq Cloud | Online |
| 🔊 **Text-to-Speech** | Đọc hướng dẫn sơ cứu bằng giọng nói | ✅ Offline |

---

## 🛠️ Tech Stack

```
Mobile:       Flutter 3.47 + Dart 3.13
Architecture: Clean Architecture 3 lớp + BLoC
Database:     Drift (SQLite) — Offline First
Cloud:        Supabase (PostgreSQL + PostGIS + RLS)
AI On-Device: Từ điển, TF-IDF, multilingual-e5-small (ONNX INT8)
AI Online:    Groq Chat Completions qua Dio
Maps:         flutter_map + OpenStreetMap
CI/CD:        Fastlane + GitHub Actions
```

---

## 🚀 Cài đặt & Chạy

### Yêu cầu
- Flutter SDK ≥ 3.47.0 và Dart SDK ≥ 3.13.0 theo `pubspec.lock`
- Android SDK 36, JDK 17, thiết bị Android API 26 trở lên
- Cần có `lib/models/build_assets/e5_small_int8.onnx` trước khi build. Nếu thiếu, xem [bước xuất model](docs/ai_pipeline/QUY_TRINH_TAO_MODEL_LOCAL.mod).

### Setup

```bash
# 1. Clone repository with Git LFS
git lfs install
git clone https://github.com/pdthang125/Trekking
cd Trekking
git lfs pull

# 2. Install dependencies
flutter pub get

# 3. Run code generation
dart run build_runner build

# 4. Run
flutter run --dart-define-from-file=.env
```

### Trợ lý AI

Tab **AI** gửi từng câu hỏi đến Groq Cloud, không gửi lịch sử trò chuyện. Người dùng không cần bật Cloud hay nhập khóa. Tab **Sơ cứu AI** luôn xử lý tại máy.

Đặt `GROQ_API_KEY` và `GROQ_MODEL` trong `.env`. Android debug tự đọc hai giá trị này khi build nếu không truyền khóa. Sau khi đổi khóa, dừng ứng dụng và chạy lại. Với các bản khác, truyền `--dart-define-from-file=.env` khi chạy hoặc build. Khóa trong ứng dụng có thể bị trích xuất. Khi phát hành công khai, nên chuyển việc gọi Groq sang backend.

Mã xử lý nằm trong `lib/features/ai_assistant` và `lib/features/first_aid`. Bộ suy luận, tài nguyên và pipeline Python nằm trong `lib/models`. Khi đã tải đủ tài nguyên bằng Git LFS, bạn có thể chạy ứng dụng mà không cần sinh lại dữ liệu hoặc cài Python.

Sau bước sinh mã, chạy kiểm thử AI từ thư mục gốc bằng lệnh sau.

```bash
flutter test lib/models/test/first_aid_pipeline_test.dart test/unit/features/first_aid test/unit/features/ai_assistant
```

Xem [báo cáo tổng quan AI](docs/ai_pipeline/TONG_QUAN_AI.md) và [quy trình tạo model local, kiểm thử ONNX thật và đối chiếu 100 câu](docs/ai_pipeline/QUY_TRINH_TAO_MODEL_LOCAL.mod).

### Supabase Setup
1. Tạo project tại [supabase.com](https://supabase.com)
2. Chạy SQL schema: `docs/supabase/schema.sql`
3. Enable PostGIS extension trong Dashboard

---

## 📁 Cấu trúc Project

```
lib/
├── core/               # Shared: error, DI, theme, router, database
├── features/
│   ├── first_aid/      # AI Sơ cứu (Domain → Data → Presentation)
│   ├── navigation/     # Bản đồ GPS
│   ├── trail/          # Lộ trình & Altitude Profile
│   ├── ai_assistant/   # Chat với Groq Cloud
│   └── auth/           # Supabase Auth
└── main.dart
```

---

## 🧪 Testing

```bash
# Run app tests and local model tests
flutter test lib/models/test/first_aid_pipeline_test.dart test

# With coverage
flutter test --coverage

# Generate HTML coverage report
genhtml coverage/lcov.info -o coverage/html
```

---

## 🔄 CI/CD với Fastlane

```bash
# Full CI pipeline
bundle exec fastlane android ci

# Build release APK only
bundle exec fastlane android build_release

# Run tests only
bundle exec fastlane android test
```

### GitHub Secrets cần thiết
| Secret | Mô tả |
|--------|-------|
| `SUPABASE_URL` | Supabase project URL |
| `SUPABASE_ANON_KEY` | Supabase anonymous key |
| `KEYSTORE_BASE64` | Android keystore (base64 encoded) |
| `KEY_STORE_PASSWORD` | Keystore password |
| `KEY_ALIAS` | Key alias |
| `KEY_PASSWORD` | Key password |

---

## 👥 Nhóm

| Vai trò | Phụ trách |
|---------|-----------|
| Leader / Full-Stack Mobile | Architecture, BLoC, CI/CD |
| AI & Backend Engineer | FastAPI, ONNX model pipeline |
| UI/UX & Maps Engineer | Figma, flutter_map, Altitude Chart |

**GVHD:** TS. Nguyễn Thanh Tuấn — VKU

---

## 📄 License

MIT License — VKU Capstone Project 2025–2026
