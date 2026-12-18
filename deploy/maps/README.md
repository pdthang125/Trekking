# Tile server OSM tự host cho demo

Tile server raster chạy cục bộ bằng Docker. Bộ dữ liệu được cắt trong bbox
107.8–109.0°E, 15.7–17.8°N quanh Đà Nẵng, Huế, Hội An và Hải Vân. Ứng dụng
chỉ tải ba gói nhỏ (Đà Nẵng/Sơn Trà, Bà Nà, Hải Vân), zoom 10–15.

## Dựng server trên Windows

1. Cài và khởi động Docker Desktop.
2. Tại thư mục repo, chạy:

   ```powershell
   .\deploy\maps\setup-central-vietnam.ps1
   ```

   Script tải PBF Việt Nam từ Geofabrik (khoảng 320 MB), dùng Osmium cắt
   bbox Trung Việt Nam, import vào PostgreSQL/render stack và mở tile server
   tại `http://localhost:8080`. Dữ liệu đầu vào và database được giữ trong
   `deploy/maps/data/` và Docker volumes; không đưa file dữ liệu lớn vào Git.

3. Kiểm tra trong trình duyệt:

   `http://localhost:8080/tile/13/6553/3727.png`

   Nếu tile trả về PNG, server đang hoạt động. Có thể xem log bằng:

   ```powershell
   docker compose -f deploy/maps/docker-compose.yml logs -f tiles
   ```

## Chạy ứng dụng

Android Emulator truy cập máy host qua `10.0.2.2`:

```powershell
flutter run --dart-define="MAP_TILE_SERVER_URL=http://10.0.2.2:8080/tile/{z}/{x}/{y}.png"
```

Thiết bị Android thật cần cùng Wi-Fi với máy host; thay `10.0.2.2` bằng địa chỉ
LAN của máy tính và cho phép cổng 8080 qua firewall. Bản release giữ chặn HTTP
cleartext; khi triển khai release, đặt tile server sau HTTPS và truyền URL HTTPS
bằng `MAP_TILE_SERVER_URL`.

Trong ứng dụng, mở **Bản đồ ngoại tuyến**, tải một trong ba gói giới hạn rồi
nhấn biểu tượng đám mây để đổi sang **BẢN ĐỒ OFFLINE**. Chế độ đó đọc tile từ
bộ nhớ ứng dụng, không gọi mạng. GPS, track và waypoint vẫn hoạt động bình
thường khi điện thoại mất mạng.

Tile hiển thị attribution OpenStreetMap trong ứng dụng. Dữ liệu OSM dùng giấy
phép ODbL; nếu phân phối sản phẩm, giữ attribution và tuân thủ điều khoản chia
sẻ dữ liệu phái sinh phù hợp.
