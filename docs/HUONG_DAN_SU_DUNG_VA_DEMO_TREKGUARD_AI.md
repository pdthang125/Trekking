# TrekGuard AI — Hướng dẫn sử dụng và kịch bản demo

> **Nếu chỉ có 5 phút trước giờ bảo vệ**, mở [kịch bản trình bày](#demo-5-phut). Chuẩn bị một chuyến đã lưu trên điện thoại, một gói bản đồ đúng khu vực và tuyến Sơn Trà trong ứng dụng.

## 1. Bắt đầu từ đâu?

| Bạn muốn làm gì? | Thao tác đầu tiên |
|---|---|
| Ghi lại quãng đường mình đi | **Bản Đồ → Bắt đầu đi**. Không cần tệp GPX. |
| Đi theo một tuyến đã có | **Bản Đồ → Tuyến khác** hoặc **⋮ → Nhập tuyến GPX từ máy** |
| Xem bản đồ khi mất mạng | Khi còn mạng, mở **Bản Đồ → ⋮ → Quản lý bản đồ offline** |
| Xem lại, xuất hoặc xóa chuyến đã lưu | **Lộ Trình → Chọn chuyến** |
| Thử lệch tuyến ngay trong lớp | Mở [Trung tâm mô phỏng](#mo-phong) từ Trang chủ |

Ba loại dữ liệu dễ nhầm khi sử dụng lần đầu

- **Bản đồ nền** cho biết địa hình xung quanh. Tải trước gói tương ứng để xem khi mất mạng.
- **Tuyến GPX** là đường dự kiến đi, gồm các tọa độ được sắp xếp theo thứ tự. Chọn tuyến để xem điểm đầu, điểm cuối, quãng đường và theo dõi tiến độ.
- **Track** là vết di chuyển thực tế từ lúc nhấn **Bắt đầu đi**. Bạn có thể xuất track thành tệp GPX để dùng lại cho lần sau.

Ví dụ, bạn đi một vòng quanh trường lần đầu bằng chế độ ghi tự do. Sau khi lưu chuyến, xuất GPX. Lần sau bạn nhập lại tệp này để đi theo đúng vòng đã ghi.

## 2. Hướng dẫn sử dụng trên điện thoại

### 2.1. Chuẩn bị chuyến đi và đọc trạng thái GPS

Tại **Trang chủ → Bắt đầu chuyến đi**, chọn **Đi tự do** hoặc **Chọn tuyến GPX**. Nếu chưa chọn GPX, app mặc định ghi tự do. Kiểm tra sai số, pin và vùng đã tải. Nhấn dòng bản đồ để chọn gói hoặc bật chế độ ngoại tuyến. Chọn **Bắt đầu ghi track** khi GPS sẵn sàng.

Nếu app bị đóng khi đang ghi, Trang chủ hiển thị chuyến tạm dừng sau khi khôi phục. Mở lại bản đồ để tiếp tục hoặc kết thúc.


Mở **Bản Đồ**, bật dịch vụ vị trí và cho phép TrekGuard sử dụng **vị trí chính xác**. Ra nơi thoáng, chờ ứng dụng hiển thị sai số và nhấn biểu tượng **Định vị lại** để đưa bản đồ về vị trí của bạn. Nhấn **Hướng dẫn** để thử lại GPS hoặc mở cài đặt quyền vị trí.

| Trạng thái | Ứng dụng xử lý thế nào? |
|---|---|
| Đang chờ GPS | Chưa có tọa độ mới đủ điều kiện. Tâm bản đồ ban đầu ở Sơn Trà không xác nhận vị trí của bạn. |
| GPS ±5 m | Sai số nhỏ. Có thể ghi track và theo dõi lệch tuyến khi đã chọn GPX. |
| GPS gần đúng, trên 25 m đến 50 m | Có thể ghi track. Cảnh báo lệch tuyến tạm ngưng. |
| GPS yếu, trên 50 m | Bỏ qua điểm này. Chưa thể bắt đầu hoặc tiếp tục ghi bằng vị trí đó. |
| Chưa có sai số GPS hoặc mất tín hiệu | Kiểm tra quyền, ra nơi thoáng và chọn **Hướng dẫn → Thử định vị lại**. |

Dấu **±** thể hiện sai số ước tính. Số càng nhỏ, vị trí càng chính xác. Nếu ngồi trong phòng và GPS báo yếu liên tục, dùng chuyến đã lưu để trình bày và chuyển sang bản mô phỏng cho phần lệch tuyến.

### 2.2. Chọn tuyến GPX có sẵn hoặc nhập từ máy

**Trang chủ → Thư viện GPX** cho phép chọn nhiều tệp một lần. Chạm một tuyến để mở trên bản đồ. Dùng **⋮** bên cạnh tên tuyến để đổi tên hoặc xóa. Các tuyến đã nhập nằm trong SQLite trên máy. Bạn có thể quản lý thư viện khi GPS đang tắt.


**Cách nhanh nhất** là mở **Bản Đồ → Tuyến khác**, chọn một trong ba tuyến đóng gói sẵn. Bạn không cần tải riêng các tệp bên dưới.

| Tuyến trong danh mục | Tệp trong dự án |
|---|---|
| Trạm Canh Gác Sơn Trà – Đỉnh Bàn Cờ | [son_tra_ban_co.gpx](../assets/maps/trails/son_tra_ban_co.gpx) |
| Hải Vân Quan – Đường mòn Bắc Sơn | [hai_van_quan.gpx](../assets/maps/trails/hai_van_quan.gpx) |
| Suối Mơ – Rừng nguyên sinh Bà Nà | [ba_na_suoi_mo.gpx](../assets/maps/trails/ba_na_suoi_mo.gpx) |

**Để thử chức năng nhập tệp**, chép một tệp trên vào thư mục Download của điện thoại hoặc dùng tệp xuất từ chuyến trước. Mở **⋮ → Nhập tuyến GPX từ máy**, chọn tệp, chạm tuyến trong thư viện và kiểm tra đường vẽ, điểm đầu, điểm cuối cùng quãng đường. Tệp cần có đuôi `.gpx`, tối đa 16 MB và ít nhất hai điểm hợp lệ trong cùng một đoạn. Tuyến Sơn Trà đi kèm không có dữ liệu cao độ.

**Để ghi tự do**, chọn **⋮ → Bỏ tuyến GPX** nếu còn tuyến cũ trên màn hình. Thao tác này gỡ tuyến tham chiếu khỏi bản đồ và giữ nguyên lịch sử chuyến đi.

### 2.3. Tải bản đồ để dùng khi mất mạng

1. Khi còn Wi-Fi hoặc dữ liệu di động, mở **Bản Đồ**. Di chuyển và phóng to bản đồ đến khu vực muốn tải hoặc chọn tuyến GPX trước.
2. Chọn **⋮ → Quản lý bản đồ offline**. Khi xem trước tuyến, cũng có thể nhấn **Tải offline**.
3. Chọn gói phù hợp theo bảng bên dưới, nhấn **Tải xuống** và theo dõi phần trăm hoàn thành.
4. Nếu cần dừng, nhấn **Dừng tải**. Mở lại gói và nhấn **Tiếp tục** để tải các phần còn thiếu.
5. Khi tải đủ, gói được chọn và nền offline tự bật. Với gói đã tải khác, nhấn **Dùng gói này**. Quay lại bản đồ và kiểm tra nhãn **OFFLINE · ĐỊA HÌNH**.
6. Tắt Wi-Fi và dữ liệu di động, giữ dịch vụ vị trí bật. Mở lại bản đồ ở đúng khu vực, phóng to và thu nhỏ để kiểm tra. Khi cần quay về nền trực tuyến, tắt công tắc cạnh **Quản lý bản đồ offline** trong menu **⋮**.

| Loại gói | Khi nào nên chọn? |
|---|---|
| **Vùng …** | Tải khu vực đang thấy trên màn hình. Phù hợp khi demo quanh trường. |
| **Hành lang · Tên tuyến** | Tải dọc tuyến GPX, bao phủ khoảng 500 m trở lên mỗi bên. Phù hợp với tuyến dài và hẹp. |
| **Đà Nẵng & Sơn Trà**, **Bà Nà – Núi Chúa**, **Đèo Hải Vân** | Chuẩn bị nhanh một khu vực có sẵn. |

Gói địa hình dùng mức thu phóng 10–14, tối đa 2.500 ô bản đồ mỗi gói. Nếu vùng quá lớn, phóng to để thu hẹp vùng rồi mở lại trình quản lý. Nền địa hình có tô bóng và đường đồng mức. App có thêm đường và nhãn quanh ba tuyến mẫu. Phóng tới mức 14 để xem nhãn. Dữ liệu trích từ [OpenStreetMap](https://www.openstreetmap.org/copyright) theo ODbL 1.0, lưu tại `assets/maps/roads.json`. Nhấn dòng nguồn dưới bản đồ để xem ghi công.

**Khi nền trống**, kiểm tra gói đã tải xong, gói đang chọn và vị trí đang xem. Tuyến GPX và các mốc vẫn có thể hiển thị khi thiếu nền. Nút thùng rác trong trình quản lý chỉ xóa gói bản đồ.

### 2.4. Ghi hành trình và theo dõi lệch tuyến

1. Chọn **Bắt đầu đi** khi có vị trí hợp lệ. Nếu hiện bảng chuẩn bị, nhấn **Bắt đầu ghi track**. Kiểm tra trạng thái **ĐANG ĐI** và bộ đếm thời gian.
2. Đi bộ một đoạn. Chấm xanh dương chỉ vị trí hiện tại, vết xanh lá là đoạn đã ghi. Khi theo GPX, đoạn còn lại hiện màu cam.
3. Chọn **Tạm dừng** lúc nghỉ. Nhấn **Tiếp tục** khi đi tiếp. Ứng dụng tạo đoạn mới và bỏ qua khoảng di chuyển khi tạm dừng.
4. Nếu cần xem đường về, mở **⋮ → Xem đường quay lại theo vết** khi đã có đủ điểm.
5. Chọn **Kết thúc chuyến → Lưu chuyến**. App mở tổng kết chuyến. Có thể xem lại trong **Lộ Trình**.

**Khi theo GPX**, ứng dụng đo khoảng cách tới đoạn gần nhất trên tuyến. Ba lần định vị hợp lệ liên tiếp xa hơn 30 m cộng sai số GPS sẽ kích hoạt cảnh báo. Ví dụ, với sai số ±5 m, khoảng cách phải vượt 35 m. Khi có ba lần liên tiếp cách tuyến dưới 20 m, cảnh báo kết thúc.

Khi lệch tuyến, xem hướng và số mét cần quay lại. Đường nét đứt đỏ nối tới điểm gần nhất trên tuyến theo đường thẳng. Địa hình và chướng ngại vật chưa được xét đến.

**Ghi nền** được thiết kế để tiếp tục khi đổi tab hoặc khóa màn hình. Mỗi điểm qua bộ lọc được ghi vào SQLite. Buộc dừng ứng dụng sẽ ngắt ghi. Khi mở lại chuyến chưa kết thúc, kiểm tra trạng thái tạm dừng và nhấn **Tiếp tục** nếu muốn ghi tiếp.

### 2.5. Ghim mốc và quản lý ảnh

- **Ghim tại vị trí hiện tại** bằng **⋮ → Thêm waypoint**. Để ghim ở vị trí tùy chọn, nhấn giữ điểm đó trên bản đồ.
- Nhập tên, chọn loại mốc, thêm ghi chú và chụp ảnh nếu cần. Nhấn **Lưu điểm mốc ngoại tuyến**. Ví dụ, lưu mốc “Cổng trường” với ghi chú “Điểm tập trung nhóm”.
- Trong khi ghi, biểu tượng máy ảnh trên thẻ chuyến đi cho phép chụp nhanh tại vị trí GPS hiện tại.
- Chạm mốc có ảnh trên bản đồ hoặc mở ảnh trong chi tiết chuyến đi. Chọn **Lưu vào thư viện** để tạo bản sao trên điện thoại.
- Chọn **Xóa ảnh** và xác nhận để xóa riêng ảnh trong ứng dụng. Tọa độ, thời gian, ghi chú và bản sao đã lưu vào thư viện vẫn còn. **Xóa mốc** sẽ bỏ cả điểm đánh dấu.

### 2.6. Xem lại, xuất GPX và xóa chuyến

Mở **Lộ Trình**, chọn chuyến để xem quãng đường, thời gian, hình dạng vết đi, các mốc và ảnh. Có thể đổi tên bằng biểu tượng bút chì.

| Mục đích | Thao tác | Kết quả |
|---|---|---|
| Lưu bản ghi ra tệp | Nhấn **Xuất GPX** ở bản đồ sau khi lưu hoặc biểu tượng xuất trong chi tiết chuyến. Chọn nơi lưu. | Tệp chứa các đoạn track, thời gian, cao độ nếu có và mốc của chuyến. Ảnh không nhúng trong GPX. |
| Gỡ tuyến đang theo | **Bản Đồ → ⋮ → Bỏ tuyến GPX** | Gỡ tuyến tham chiếu. Vẫn giữ tệp gốc và chuyến đã ghi. |
| Xóa chuyến đã lưu | Nhấn thùng rác trong danh sách hoặc chi tiết chuyến → **Xóa chuyến** | Xóa mềm trên máy. Chuyến và mốc bị ẩn khỏi lịch sử và bản đồ. Tệp đã xuất và ảnh trong thư viện vẫn còn. |
| Giải phóng dung lượng gói bản đồ | **Quản lý bản đồ offline → Thùng rác** | Xóa các ô bản đồ của gói. Giữ nguyên lịch sử chuyến đi. |

Chuyến đang ghi hoặc tạm dừng chưa có nút xóa. Hãy kết thúc và lưu chuyến trước.

<a id="demo-5-phut"></a>
## 3. Kịch bản demo 5 phút cho giảng viên

### Chuẩn bị trước giờ trình bày

- [ ] Dùng điện thoại ghi một vòng 300–500 m quanh trường. Tạm dừng một lần, tiếp tục, thêm một mốc có ghi chú và một ảnh.
- [ ] Lưu chuyến với tên **Vòng quanh trường**, xuất GPX vào Download và thử nhập lại tệp.
- [ ] Tải gói **Vùng …** quanh trường. Kiểm tra nền địa hình khi tắt mạng.
- [ ] Tạo một chuyến phụ để minh họa xóa, giữ nguyên chuyến chính.
- [ ] Kết thúc chuyến thật trước khi mở mô phỏng. Tải gói Đà Nẵng & Sơn Trà nếu muốn xem nền địa hình khi mất mạng.
- [ ] Chuẩn bị ảnh chụp màn hình hoặc video ngắn ghi ngoài trời nếu phòng học bắt GPS kém.

**Lời mở đầu gợi ý**

> Em sẽ trình bày một chuyến đi từ lúc chuẩn bị tuyến đến lúc xuất lại hành trình. Phần đầu dùng dữ liệu em đã ghi quanh trường. Phần cuối dùng mô phỏng để giảng viên quan sát tình huống lệch tuyến ngay trong lớp.

| Thời gian | Thao tác trình diễn | Điều cần chỉ cho giảng viên |
|---|---|---|
| 0:00–0:40 | Mở **Bản Đồ → Hướng dẫn**, chỉ trạng thái GPS. | Ý nghĩa sai số và cách ứng dụng xử lý tín hiệu yếu. |
| 0:40–1:25 | Mở quản lý offline, chỉ gói quanh trường, dung lượng và trạng thái đã chọn. Tắt Wi-Fi và dữ liệu di động trên điện thoại. | Bản đồ vẫn hiển thị trong vùng đã tải. |
| 1:25–2:05 | Nhập tệp **Vòng quanh trường** từ Download. | Đường dự kiến, điểm đầu và cuối, quãng đường khi mất mạng. |
| 2:05–2:55 | Nếu GPS đủ tốt, nhấn **Bắt đầu đi → Tạm dừng → Tiếp tục → Kết thúc chuyến**. Nếu GPS yếu, mở chuyến đã chuẩn bị. | Phân biệt đường dự kiến với quãng đường thực tế và các đoạn ghi. |
| 2:55–3:45 | Mở **Lộ Trình → Vòng quanh trường**. Mở một ảnh, chỉ tọa độ, thời gian và ghi chú. Mở hộp thoại xuất GPX. | Dữ liệu vẫn đọc được sau khi kết thúc chuyến. |
| 3:45–4:35 | Vào **Trang chủ → Trung tâm mô phỏng**, chọn Sơn Trà, bắt đầu ghi và thử **Điều khiển → Đi lệch 120 m → Về tuyến**. | Khoảng cách lệch xuất hiện sau nhiều điểm liên tiếp và biến mất khi quay lại tuyến. |
| 4:35–5:00 | Về Trang chủ, thoát mô phỏng. Mở hộp thoại xóa chuyến phụ, chọn **Hủy** hoặc xác nhận nếu đúng chuyến phụ. | Phân biệt xóa chuyến, xóa ảnh và xóa gói bản đồ. |

**Lời kết gợi ý**

> Khi không có mạng, em vẫn xem được nền đã tải, theo tuyến GPX, ghi GPS và mở lại chuyến đã lưu. Độ chính xác phụ thuộc thiết bị và môi trường. Ứng dụng tạm ngưng cảnh báo khi sai số vượt ngưỡng để giảm cảnh báo sai.

<a id="mo-phong"></a>
## 4. Các kịch bản demo bổ sung

### A. Mô phỏng lệch tuyến trong phòng học

Chạy ứng dụng chính với cấu hình cá nhân từ thư mục gốc dự án.

```powershell
flutter run --dart-define-from-file=.env
```

Flutter đọc cấu hình khi biên dịch. Sau khi chỉnh `.env`, dừng app và chạy lại lệnh trên. Trợ lý AI hiện dùng Groq. Supabase cần URL và khóa dự án. Ghi track, quản lý GPX và xem bản đồ đã tải hoạt động cục bộ.

1. Mở **Trang chủ → Trung tâm mô phỏng**, chọn Sơn Trà và tốc độ 5×. Nhấn **Mở bản đồ mô phỏng → Bắt đầu ghi track**.
2. Ở **Điều khiển**, chọn sai số ±5 m và **Đi lệch 120 m**. Chờ vài lần định vị rồi chọn **Về tuyến**.
3. Kết thúc chuyến, xem tổng kết và xuất GPX nếu cần. Về **Trang chủ → Thoát mô phỏng** để trở lại GPS thiết bị. Chuyến và ảnh tạm bị xóa khi thoát phiên.

Điểm vào cũ `lib/demo/main.dart` vẫn dùng được cho minh họa riêng trên máy ảo.

### B. Chứng minh ghi nền ngoài trời

1. Bắt đầu ghi tự do tại một nơi thoáng, có GPS ổn định. Đi bộ một đoạn.
2. Chuyển sang tab khác rồi khóa màn hình. Tiếp tục đi bộ khoảng một phút.
3. Mở lại bản đồ, kiểm tra vết đi trong thời gian khóa màn hình. Tạm dừng, đi thêm một đoạn, tiếp tục rồi lưu chuyến.
4. Mở chi tiết chuyến và xuất GPX. Chỉ ra hai đoạn ghi tách biệt. Nếu thời gian trên lớp ngắn, trình chiếu video đã quay trước.

### C. Gián đoạn khi tải bản đồ

1. Khi có mạng, chọn một gói chưa tải, nhấn **Tải xuống**, sau đó **Dừng tải** trước khi hoàn tất.
2. Cho giảng viên xem dung lượng đã lưu và nút **Tiếp tục**. Tải tiếp đến khi gói chuyển sang **Đã chọn**.
3. Tắt mạng và kiểm tra vùng đã tải. Nếu cần xóa để minh họa, chỉ xóa gói phụ sau khi hoàn thành phần demo ngoại tuyến.

### D. Sơ cứu và trợ lý AI

1. Khi điện thoại đang mất mạng, mở **Sơ Cứu → Xem tất cả hướng dẫn**. Chọn một mục để minh họa việc đọc nội dung lưu trên máy.
2. Có thể nhập mô tả tình huống giả định, kiểm tra các triệu chứng được nhận diện và nhấn **Xác nhận và xem gợi ý**. Kết quả chỉ mang tính tham khảo.
3. Mở tab **AI** để chỉ trạng thái mất kết nối. Khi có mạng và đã cấu hình Groq, thử câu hỏi “Tôi cần chuẩn bị những vật dụng gì cho chuyến đi bộ một ngày?”. Câu hỏi khi mất mạng không tự gửi lại.

## 5. Chức năng đã triển khai và giới hạn

Bảng này mô tả chức năng có trong mã nguồn hiện tại. Những mục phụ thuộc cảm biến, hệ điều hành và quyền truy cập cần được xác nhận trên thiết bị dùng để trình diễn.

| Nhóm | Đã triển khai | Giới hạn cần nói rõ |
|---|---|---|
| GPS và ghi track | Xin quyền, hiển thị sai số, lọc nhiễu, bắt đầu, tạm dừng, tiếp tục, kết thúc, lưu từng điểm hợp lệ vào SQLite | Khả năng ghi nền phụ thuộc quyền và chính sách pin. Buộc dừng ứng dụng sẽ ngắt ghi. |
| Bản đồ offline | Tải vùng hoặc hành lang, xem tiến độ và dung lượng, dừng, tải tiếp, chọn và xóa gói, hiển thị nguồn | Cần mạng để tải lần đầu. Đường và địa danh bổ sung chỉ có quanh ba tuyến mẫu. |
| GPX | Ba tuyến có sẵn, nhập nhiều tệp, đổi tên, xóa tuyến, xem tiến độ, xuất bản ghi nhiều đoạn kèm mốc | Cao độ tùy dữ liệu nguồn. GPX không chứa nền bản đồ. |
| Lệch tuyến | Xét khoảng cách, sai số và số lần liên tiếp. Bản thật có rung, hướng và khoảng cách quay lại | Cần đang ghi và có tuyến GPX. Đường quay lại là hướng tham khảo. |
| Mốc và ảnh | Tọa độ, thời gian, phân loại, ghi chú, ảnh trong bộ nhớ ứng dụng, lưu vào thư viện và xóa riêng ảnh | Cần quyền máy ảnh và quyền lưu ảnh theo hệ điều hành. |
| Lịch sử | Xem chi tiết, đổi tên, xuất GPX, xóa có xác nhận | Xóa chuyến hiện là xóa mềm. |
| Sơ cứu | Tra cứu cẩm nang, nhận diện và xác nhận triệu chứng, xem gợi ý, công cụ nhịp CPR | Dùng để tham khảo. |
| Trợ lý AI | Gửi câu hỏi đến Groq Cloud, hiển thị trạng thái kết nối và quản lý hội thoại | Cần mạng và cấu hình dịch vụ. |
| SOS | Lấy vị trí thiết bị, hiển thị thời điểm và sai số, sao chép nội dung, mở sơ cứu | Không tự gửi tin, gọi cứu hộ hay phát còi. Phiên mô phỏng chỉ xem trước. |
| Mô phỏng | Điều khiển vị trí, tốc độ, tín hiệu và lệch tuyến | Dữ liệu tách khỏi lịch sử thật. |

## 6. Câu hỏi giảng viên có thể đặt

**Tại sao tắt Internet mà vẫn thấy vị trí?** Thiết bị có thể nhận tín hiệu định vị vệ tinh độc lập với kết nối dữ liệu. Nền bản đồ đã tải và GPX được đọc từ bộ nhớ máy.

**Vì sao đứng ở trường mà chọn Sơn Trà lại báo lệch tuyến?** Bản thật luôn so sánh vị trí thiết bị với tuyến đang chọn. Để minh họa tại trường, dùng GPX quanh trường. Để trình diễn Sơn Trà trong lớp, dùng bản mô phỏng.

**Làm sao chứng minh ứng dụng lưu được dữ liệu?** Mở lại ứng dụng khi tắt mạng, vào **Lộ Trình**, mở chuyến đã ghi, xem ảnh và xuất GPX. Sau đó nhập lại tệp và đối chiếu quãng đường.

**Vì sao bản đồ tải về trông khác nền trực tuyến?** Nền trực tuyến dùng OpenStreetMap. Ứng dụng tải dữ liệu độ cao Mapzen để dựng lớp địa hình ngoại tuyến. Xem [nguồn dữ liệu và quy trình kiểm tra chi tiết](KIEM_THU_DIEU_HUONG.md).
