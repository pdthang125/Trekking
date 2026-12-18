# TrekGuard · Điều hướng ngoại tuyến

Chạy ứng dụng bằng `flutter run`. Bản trình diễn chạy riêng bằng `flutter run -t lib/demo/main.dart` hoặc `run_demo.bat`. Bản trình diễn chỉ phát lại tuyến Sơn Trà trong bộ nhớ. Các chuyến mô phỏng cũ có nhãn “MÔ PHỎNG GPX” vẫn nằm trong SQLite và được loại khỏi lịch sử thật.

## Kiểm tra trên điện thoại

1. Mở **Bản đồ** khi dịch vụ vị trí tắt, sau đó từ chối quyền. Kiểm tra không có chấm GPS và không tạo chuyến. Chạm trạng thái GPS để cấp lại quyền. Tâm bản đồ ban đầu ở Sơn Trà chỉ dùng để xem bản đồ.
2. Mở **⋮ → Nhập tuyến GPX từ máy**. Kiểm tra tên, điểm đầu và cuối, quãng đường. Dùng thử `assets/maps/trails/son_tra_ban_co.gpx` nếu chưa có tệp. Tệp này không có cao độ.
3. Khi có mạng, chọn **Tải offline**. Chọn hành lang tuyến hoặc vùng màn hình. Thử dừng và tải tiếp, kiểm tra dung lượng và gói được chọn. Khi cần tải vùng khác, di chuyển bản đồ rồi vào **⋮ → Quản lý bản đồ offline**. Gói hành lang bao phủ khoảng 500 m trở lên mỗi bên tuyến. Giới hạn mỗi gói là 2.500 tile.
4. Bật chế độ máy bay, giữ GPS bật và mở lại ứng dụng. Kiểm tra nền địa hình ở đúng vùng đã chọn. Khi chưa tải nền, bật công tắc offline trong **⋮** để xem tuyến, vết và mốc trên nền trống. Tìm kiếm địa điểm cần mạng.
5. Khi GPS báo sai số tối đa 50 m, chọn **Bắt đầu đi**. Đổi tab, khóa màn hình vài phút và di chuyển ngoài trời. Kiểm tra thông báo Android và các điểm mới sau khi mở lại. Tạm dừng, di chuyển rồi tiếp tục. Hai đoạn phải tách rời. Thử đóng hẳn tiến trình và mở lại, chuyến được khôi phục ở trạng thái tạm dừng.
6. Kiểm tra lệch tuyến ở nơi an toàn bằng GPX thử nghiệm. Cảnh báo chỉ hoạt động với sai số tối đa 25 m. Ba lần định vị liên tiếp xa hơn 30 m cộng sai số GPS sẽ kích hoạt rung. Ba lần liên tiếp dưới 20 m sẽ tắt cảnh báo. Đường nét đứt chỉ hướng thẳng tới hình chiếu gần nhất, chưa tính vật cản và địa hình.
7. Nhấn giữ bản đồ hoặc chọn **⋮ → Thêm waypoint**. Ghi chú và chụp ảnh. Mở mốc rồi **Lưu vào thư viện**, **Xóa ảnh**. Kiểm tra ảnh trong thư viện và tọa độ, thời gian, ghi chú của mốc còn nguyên. Kiểm tra lại trong **Lộ Trình**.
8. Kết thúc và lưu. Xuất GPX từ bản đồ hoặc từ chi tiết chuyến đi, chọn nơi lưu bằng hộp thoại hệ thống. Nhập lại tệp khi mất mạng. Kiểm tra từng đoạn, thời gian và cao độ. Xóa gói địa hình và kiểm tra GPX cùng lịch sử còn nguyên.

## Nguồn bản đồ

- Nền trực tuyến dùng © OpenStreetMap contributors, [ODbL](https://www.openstreetmap.org/copyright). [Chính sách máy chủ raster](https://operations.osmfoundation.org/policies/tiles/) cấm tải trước hàng loạt. Ứng dụng chỉ yêu cầu tile trong lúc xem, đặt User-Agent và lưu cache HTTP riêng.
- Gói ngoại tuyến tải dữ liệu độ cao [Mapzen Terrain Tiles trên AWS Open Data](https://registry.opendata.aws/terrain-tiles/) qua [đầu cuối S3 Terrarium](https://github.com/tilezen/joerd/blob/master/docs/use-service.md). Ứng dụng dựng ảnh tô bóng và đường đồng mức trên máy ở zoom 10–14. Không có đường phố hay nhãn địa danh trong lớp này. Xem [ghi công và điều kiện của từng nguồn dữ liệu](https://github.com/tilezen/joerd/blob/master/docs/attribution.md) hoặc chạm dòng nguồn ở cạnh dưới bản đồ.
- Dữ liệu GPS và ảnh lưu trong vùng riêng của ứng dụng. Tải gói bản đồ gửi các chỉ số tile của khu vực tới nhà cung cấp. Để kiểm tra hoàn toàn ngoại tuyến, tải gói trước và tắt mạng. Việc ghi nền phụ thuộc quyền và chính sách tiết kiệm pin của hệ điều hành. Buộc dừng ứng dụng sẽ ngắt việc ghi.

## Kiểm thử tự động

Chạy `flutter test` hoặc `flutter test test/unit/features/navigation` để chỉ chạy nhóm điều hướng. Các test dùng SQLite trong bộ nhớ và nguồn GPS giả lập bên trong bộ test.
