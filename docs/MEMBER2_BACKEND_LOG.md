# 📋 MEMBER 2 — Nhật Ký Công Việc Backend & Supabase PostGIS

> **Người thực hiện:** Member 2 — AI & Backend Specialist  
> **Dự án:** TrekGuard AI — Capstone VKU  
> **Cập nhật lần cuối:** 2026-12-17

---

## ✅ NHỮNG GÌ ĐÃ HOÀN THÀNH

### 1. 🗄️ Supabase PostGIS Setup — `docs/supabase/`

#### `schema.sql` (đã có sẵn — giữ nguyên)
Các bảng cốt lõi đã được thiết lập từ trước:
- `profiles` — Hồ sơ người dùng, trigger tự tạo khi đăng ký
- `trips` — Chuyến đi trekking
- `track_points` — Điểm GPS với `GEOGRAPHY(POINT, 4326)` + GIST index
- `waypoints` — Điểm đánh dấu với PostGIS
- `first_aid_guides` — Cẩm nang sơ cứu (public read, admin write)
- RLS (Row Level Security) cho tất cả bảng

#### `schema_v2.sql` (**MỚI**)
Mở rộng thêm:
- **`sos_events`** — Lưu sự kiện SOS khẩn cấp + PostGIS location + trạng thái (active/resolved/false_alarm)
- **`elevation_cache`** — Cache dữ liệu độ cao từ API (giảm số lần gọi API)
- **Mở rộng `waypoints`**: thêm `waypoint_type` (water_source/campsite/danger/shelter...), `icon_emoji`, `photo_url`
- **Mở rộng `trips`**: thêm `elevation_gain`, `elevation_loss`, `avg_speed_kmh`, `status`
- **3 PostGIS RPC Functions**:
  - `calculate_trip_distance(trip_id)` — Tính khoảng cách bằng `ST_Distance` PostGIS
  - `get_trip_bounds(trip_id)` — Lấy bounding box địa lý của chuyến đi
  - `find_nearest_waypoints(lat, lng, radius, limit)` — Tìm waypoint gần nhất bằng `ST_DWithin`
- **Thêm triggers `updated_at`** cho `profiles` và `waypoints`

> **Cách chạy:** Supabase Dashboard → SQL Editor → chạy `schema.sql` trước, rồi `schema_v2.sql`

---

### 2. 🧭 Navigation Backend — `lib/features/navigation/`

#### Datasources mới:
| File | Mô tả |
|------|-------|
| `trip_local_datasource.dart` | CRUD Trip trên Drift SQLite: tạo, lấy, cập nhật, kết thúc, xoá mềm, đếm track points/waypoints |
| `trip_remote_datasource.dart` | Tải Trip lên Supabase, gọi PostGIS RPC functions (`calculate_trip_distance`, `get_trip_bounds`, `find_nearest_waypoints`) |
| `elevation_service.dart` | Tính ElevationStats (gain/loss/max/min/avg), cache elevation vào Supabase; **chừa chỗ** `_fetchFromElevationApi()` để gắn Open-Elevation API |

#### Domain mới:
| File | Mô tả |
|------|-------|
| `trip_repository.dart` | Hợp đồng repository cho Trip management |
| `trip_usecases.dart` | 7 use cases: Create, GetAll, GetActive, End, Delete, GetSummary, Sync |

#### Repository mới:
| File | Mô tả |
|------|-------|
| `trip_repository_impl.dart` | Offline-First: local trước, sync lên cloud khi có mạng |

#### Fix:
- `navigation_local_datasource.dart` — Sửa kiểu `List<int>` → `List<String>` cho `getUnsyncedTrackPointIds()` và `markTrackPointsSynced()` (UUID là text, không phải int)

#### Cập nhật entities:
- `navigation_entities.dart` — Mở rộng `TripEntity` thêm các helper: `isActive`, `duration`, `avgSpeedKmh`, `copyWith()`; thêm class `TripSummary`

---

### 3. 🆘 SOS Backend — `lib/features/sos/` (**MỚI hoàn toàn**)

| File | Mô tả |
|------|-------|
| `domain/entities/sos_entities.dart` | Entity `SosEvent` với trạng thái enum `SosStatus` |
| `domain/repositories/sos_repository.dart` | Hợp đồng repository |
| `domain/usecases/sos_usecases.dart` | 3 use cases: Create, GetHistory, Sync |
| `data/datasources/sos_local_datasource.dart` | CRUD SosEvent trên Drift SQLite |
| `data/datasources/sos_remote_datasource.dart` | Upload SOS lên Supabase PostGIS (kèm vị trí địa lý `POINT(lng lat)`) |
| `data/repositories/sos_repository_impl.dart` | **Ưu tiên cao**: cố gắng đẩy lên cloud ngay khi tạo SOS, nếu không có mạng thì queue để sync sau |

---

### 4. 🔐 Auth Backend — `lib/features/auth/` (**MỚI hoàn toàn**)

| File | Mô tả |
|------|-------|
| `domain/entities/auth_entities.dart` | Entity `UserProfile` |
| `domain/repositories/auth_repository.dart` | Hợp đồng repository |
| `data/repositories/auth_repository_impl.dart` | Cài đặt với Supabase Auth: login, register, logout, updateProfile trên bảng `profiles` |

> **Lưu ý:** `AuthBlocHandler` đã tồn tại ở presentation layer và dùng `SupabaseClient` trực tiếp — file này cung cấp thêm lớp repository chuẩn Clean Architecture.

---

### 5. 🔄 SyncService nâng cấp — `lib/core/network/sync_service.dart`

Thay thế hoàn toàn file cũ bằng phiên bản đầy đủ:
- **Thứ tự ưu tiên đồng bộ**: SOS → Trips → Track Points → Waypoints → First Aid seed
- **Guard `_isSyncing`** tránh chạy song song
- Ghi log chi tiết từng bước
- Xử lý lỗi từng module độc lập (1 module lỗi không dừng các module khác)
- Cập nhật constructor nhận thêm `TripLocalDatasource`, `TripRemoteDatasource`, `SosLocalDatasource`, `SosRemoteDatasource`

---

### 6. 💉 Dependency Injection — `lib/core/di/injection_container.dart`

Cập nhật:
- Đăng ký `Connectivity` singleton (dependency của `NetworkInfo`)
- Xử lý Supabase chưa khởi tạo (Offline mode) an toàn hơn

---

### 7. Chức năng AI

Xem [báo cáo tổng quan AI](ai_pipeline/TONG_QUAN_AI.md) và [quy trình tạo model ngoại tuyến](ai_pipeline/QUY_TRINH_TAO_MODEL_LOCAL.mod).

---

## 📁 DANH SÁCH FILE ĐÃ TẠO / SỬA ĐỔI

```
docs/
  supabase/
    schema_v2.sql                           ← MỚI

lib/
  core/
    di/
      injection_container.dart              ← CẬP NHẬT
    network/
      sync_service.dart                     ← CẬP NHẬT (viết lại hoàn toàn)
  
  features/
    auth/
      domain/
        entities/auth_entities.dart         ← MỚI
        repositories/auth_repository.dart   ← MỚI
      data/
        repositories/
          auth_repository_impl.dart         ← MỚI

    navigation/
      domain/
        entities/navigation_entities.dart   ← CẬP NHẬT (mở rộng TripEntity)
        repositories/trip_repository.dart   ← MỚI
        usecases/trip_usecases.dart         ← MỚI
      data/
        datasources/
          navigation_local_datasource.dart  ← FIX (UUID type)
          trip_local_datasource.dart        ← MỚI
          trip_remote_datasource.dart       ← MỚI
          elevation_service.dart            ← MỚI
        repositories/
          trip_repository_impl.dart         ← MỚI

    sos/
      domain/
        entities/sos_entities.dart          ← MỚI
        repositories/sos_repository.dart    ← MỚI
        usecases/sos_usecases.dart          ← MỚI
      data/
        datasources/
          sos_local_datasource.dart         ← MỚI
          sos_remote_datasource.dart        ← MỚI
        repositories/
          sos_repository_impl.dart          ← MỚI

  models/                                   ← dữ liệu, pipeline, ONNX và bộ suy luận
  features/ai_assistant/                    ← Groq và local
  features/first_aid/                       ← xác nhận triệu chứng và cẩm nang
```

---

## ⏳ VIỆC CÒN LẠI (Member 2)

### Tuần 5–6
- [ ] **Benchmark SyncService** bằng cách tạo 1000+ track points giả, đo thời gian upload Supabase
- [ ] **Stress test**: kiểm tra Supabase khi nhận đồng loạt track points
- [ ] **Viết chương báo cáo** về kiến trúc backend Offline-First + PostGIS

### Tuần 7
- [ ] **Chuẩn bị bảng số liệu** cho Hội đồng

---

## 🔧 VIỆC CỦA MEMBER 1 (cần phối hợp)

Sau khi Member 2 hoàn thành, **Member 1 cần**:
1. Chạy `dart run build_runner build --delete-conflicting-outputs` để sinh lại `injection_container.config.dart`
2. Đăng ký các repository/datasource mới vào DI container nếu build_runner không tự phát hiện
3. Tích hợp `TripLocalDatasource` và `TripRemoteDatasource` vào `SyncService` constructor

---

## 🗒️ GHI CHÚ KỸ THUẬT

### PostGIS POINT format
```dart
// Luôn dùng: POINT(longitude latitude) — longitude trước, latitude sau
'location': 'POINT(${point.longitude} ${point.latitude})'

// Đọc lại:
'ST_X(location::geometry) as lng'   // longitude
'ST_Y(location::geometry) as lat'   // latitude
```

### RLS Policy — Supabase
Mọi thao tác từ Flutter client cần user đã đăng nhập (`auth.uid() != null`).  
Ngoại lệ: `first_aid_guides` — public read, không cần auth.

### Offline-First Flow
```
Người dùng thao tác
        ↓
  Lưu vào Drift SQLite (synced = false)
        ↓
  Có mạng? → SyncService.syncAll()
        ↓
  Upload lên Supabase
        ↓
  Đánh dấu synced = true
```

