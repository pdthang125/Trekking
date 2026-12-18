# TrekGuard AI — Chia sẻ vị trí

**Bản thảo 0.1 · Chờ thảo luận · Chưa triển khai**

## 1. Người dùng cần giải quyết việc gì?

| Tình huống | Người nhận cần thấy | Đề xuất |
| --- | --- | --- |
| Tôi đang đợi ở ngã ba và muốn bạn đi cùng tìm được tôi. | Một điểm có thể mở trên bản đồ, kèm giờ đo và sai số. | Gửi một lần |
| Tôi đi một mình và muốn người nhà biết tôi đã tới đâu. | Điểm mới nhất, lần cập nhật cuối và thời hạn được xem. | Chia sẻ trực tiếp có thời hạn |
| Cả đoàn muốn thấy nhau khi tách nhóm. | Nhiều người trên cùng bản đồ, mỗi người tự bật và tắt chia sẻ. | Cần thiết kế nhóm và quyền thành viên riêng |

**Đề xuất làm trước việc gửi một lần** nếu ưu tiên hẹn gặp và người nhận không cài TrekGuard. Nếu mục tiêu chính là để người nhà theo dõi hành trình, chọn chia sẻ trực tiếp ngay từ đầu. Một tin nhắn chứa tọa độ sẽ không tự cập nhật khi người gửi di chuyển.

## 2. Điểm tích hợp hiện có

- [Bản đồ điều hướng](../lib/features/navigation/presentation/pages/navigation_page.dart) có chế độ MÔ PHỎNG và GPS THẬT. Khi mở lại chuyến, bản đồ có thể hiển thị điểm đã lưu. Tâm bản đồ, điểm trên tuyến GPX và biểu tượng người đi đều không đủ để xác nhận vị trí hiện tại.
- [Màn hình SOS](../lib/features/sos/presentation/pages/sos_page.dart) có thao tác sao chép tin nhắn cứu hộ. Chia sẻ thông thường dùng lời nhắn trung tính, không tạo sự kiện SOS. Bật SOS cũng không tự cấp quyền theo dõi.
- [Schema Supabase](supabase/schema.sql) có dữ liệu chuyến đi và điểm hành trình. Người nhận không cần quyền đọc các bảng này để xem một vị trí.

## 3. Phương án A — Gửi một lần

### Luồng trên điện thoại

1. Trên bản đồ, chọn **Chia sẻ vị trí** cạnh nút định vị. Dùng được cả khi chưa ghi hành trình hoặc đã tạm dừng ghi.
2. Nếu đang mô phỏng, hiện “Bạn đang dùng vị trí mô phỏng” cùng lựa chọn **Chuyển sang GPS thật** hoặc **Hủy**. Giữ nguyên chuyến mô phỏng nếu người dùng hủy. Nếu đang ghi mô phỏng, yêu cầu kết thúc ghi trước khi đổi nguồn để tránh trộn dữ liệu.
3. Kiểm tra quyền vị trí khi dùng ứng dụng và dịch vụ định vị. Lấy mẫu mới từ thiết bị. Nếu chưa có mẫu hợp lệ sau 15 giây, cho phép **Thử lại** hoặc **Hủy**.
4. Mở bảng xem trước với ghim, tọa độ, thời gian đo, sai số ước tính và nội dung sẽ gửi. Có **Cập nhật**, **Chia sẻ…**, **Sao chép** và **Hủy**. Nếu chưa tải được nền bản đồ, vẫn hiện đủ thông tin dạng chữ.
5. **Chia sẻ…** mở bảng chia sẻ hệ thống để người dùng chọn ứng dụng và người nhận. **Sao chép** đưa cùng nội dung vào bộ nhớ tạm. Đóng bảng chia sẻ không chứng minh tin đã gửi hoặc đã đến nơi.

### Ví dụ nội dung người nhận nhìn thấy

> Đây là vị trí của mình lúc 09:42 ngày 18/12/2026 (UTC+7).  
> 16.12345, 108.23456 · Sai số khoảng 18 m  
> https://www.google.com/maps/search/?api=1&query=16.12345,108.23456  
> Vị trí này không tự cập nhật.

Tọa độ trên chỉ để minh họa. Dùng giờ đo thực tế kèm múi giờ của thiết bị. Đặt vĩ độ trước kinh độ, dùng dấu chấm thập phân. Không kèm mã tài khoản, tên chuyến, ảnh hay lịch sử di chuyển.

### Quy tắc đề xuất

| Điều kiện | Hành vi |
| --- | --- |
| Thiếu quyền hoặc định vị đang tắt | Giải thích nguyên nhân, cho phép cấp quyền hoặc mở cài đặt và thử lại. Không xin quyền chạy nền. |
| Mẫu mô phỏng, thiếu giờ đo, tọa độ ngoài phạm vi hoặc thiếu thông tin sai số | Không cho chia sẻ. Không thay thế bằng tọa độ mặc định hoặc điểm đã lưu. |
| Mẫu quá 60 giây khi bấm chia sẻ hoặc sao chép | Khóa cả hai thao tác và yêu cầu cập nhật. Nếu điểm thay đổi, hiển thị lại để xác nhận. |
| Sai số trên 50 m | Hiện cảnh báo kèm số mét và lựa chọn **Đo lại** hoặc **Vẫn dùng điểm này**. Giữ sai số trong tin nhắn. |
| Mất Internet nhưng có mẫu hợp lệ | Vẫn tạo được nội dung và sao chép. Việc chuyển tin tùy kênh và kết nối. Không tự gửi lại khi có mạng. |
| Người dùng hủy | Không tạo bản ghi chia sẻ, không tự sao chép, không thay đổi trạng thái ghi chuyến. |

Các ngưỡng 15 giây, 60 giây và 50 m là giả định để thử ngoài thực địa, đặc biệt ở nơi có tán cây dày.

**Quyền riêng tư.** Hiện trước khi chuyển nội dung ra ngoài ứng dụng “Người nhận có thể lưu hoặc chuyển tiếp tọa độ này. Bạn không thể thu hồi bản sao đã gửi.” Không tải điểm lên Supabase cho thao tác này. Không ghi tọa độ hay URL vào log và phân tích sử dụng. Khi mở liên kết, dịch vụ bản đồ sẽ nhận tọa độ.

## 4. Phương án B — Chia sẻ trực tiếp có thời hạn

**Luồng đề xuất.** Người gửi đăng nhập, chọn **Chia sẻ trực tiếp**, chọn 30 phút, 1 giờ hoặc 4 giờ, xem giờ hết hạn và xác nhận. Chỉ tạo liên kết sau khi máy chủ nhận điểm thật đầu tiên. Trên bản đồ luôn có thanh “Đang chia sẻ đến 14:30” và nút **Dừng chia sẻ**. Hủy bảng gửi liên kết vẫn để phiên hoạt động, vì vậy cần hiện ngay tùy chọn dừng.

**Người xem.** Đề xuất trang web mở bằng liên kết riêng để người nhà không cần tài khoản. Bất kỳ ai có liên kết đều xem được trong thời hạn, kể cả người được chuyển tiếp. Giải thích điều này trước khi bật. Nếu cần giới hạn theo danh tính hoặc thu hồi riêng từng người, dùng lời mời theo tài khoản.

| Trạng thái | Người gửi | Người xem |
| --- | --- | --- |
| Bình thường | Thấy thời điểm máy chủ nhận cập nhật gần nhất. | Thấy một ghim, giờ đo, sai số và tuổi của điểm. |
| Quá 3 phút chưa có điểm mới | Hiện nguyên nhân nếu biết, chẳng hạn mất mạng hoặc mất quyền GPS. | Ghim chuyển xám, ghi “Vị trí cuối cách đây 5 phút” theo tuổi thực tế. Không suy đoán người gửi đang đứng yên hay gặp nạn. |
| Có mạng lại | Kiểm tra phiên vẫn còn hiệu lực rồi gửi một mẫu mới. | Không phát lại đường đi trong khoảng mất mạng. |
| Dừng khi mất mạng | Ngừng gửi ngay trên máy, lưu yêu cầu thu hồi và ưu tiên gửi khi kết nối lại. Báo rõ điểm cuối có thể còn xem được đến khi máy chủ xác nhận hoặc phiên hết hạn. | Điểm cuối có thể còn hiển thị trong thời gian đó. |
| Đã thu hồi hoặc hết hạn | Muốn chia sẻ lại phải tạo phiên mới. | Xóa ghim trên trang đang mở khi nhận trạng thái kết thúc. Liên kết cũ không trả tọa độ. |

### Các quyết định kỹ thuật cần kiểm chứng trước khi cam kết

- Thử cập nhật mỗi 60 giây khi ứng dụng ở tiền cảnh. Đo hao pin và độ trễ trên Android và iOS khi di chuyển, đứng yên và mất mạng. Nếu cần theo dõi khi khóa màn hình, kiểm chứng quyền chạy nền và hành vi khi hệ điều hành dừng ứng dụng trước khi chốt phạm vi.
- Tách việc ghi hành trình khỏi chia sẻ. Tạm dừng ghi không dừng chia sẻ và phải nhắc rõ trên giao diện. Đề xuất tự dừng khi kết thúc chuyến gắn với phiên, đăng xuất hoặc chuyển sang mô phỏng. Áp dụng quy tắc thu hồi ngoại tuyến ở trên.
- Máy chủ quản lý chủ phiên, thời hạn, trạng thái thu hồi và một điểm mới nhất kèm giờ đo, giờ nhận, sai số. Chỉ chủ phiên được cập nhật hoặc dừng. Từ chối mẫu cũ đến muộn và mọi cập nhật sau khi đóng phiên.
- Dùng liên kết có mã ngẫu nhiên khó đoán, chỉ lưu bản băm của mã. Kiểm tra hiệu lực ở máy chủ mỗi lần đọc. Không đưa tọa độ vào URL chia sẻ trực tiếp, bản xem trước liên kết hay log. Tránh lưu đệm dữ liệu vị trí. Xóa điểm khi đóng phiên và kiểm tra lịch dọn dữ liệu hết hạn.
- Trang xem phải tự ẩn điểm khi đến hạn kể cả lúc mất mạng. Thu hồi không xóa được thông tin người xem đã lưu. Không phát SOS tự động khi ngừng cập nhật.

## 5. Kịch bản nghiệm thu

| Mã | Thử nghiệm | Kết quả mong đợi |
| --- | --- | --- |
| A1 | Mở ứng dụng ở chế độ mô phỏng hoặc khôi phục chuyến cũ khi GPS chưa sẵn sàng. | Không thể gửi điểm Sơn Trà giả lập hay điểm cuối của chuyến cũ. |
| A2 | Kéo bản đồ sang nơi khác, sau đó chia sẻ khi chưa bắt đầu chuyến. | Tin nhắn và liên kết cùng trỏ đến mẫu thiết bị được xác nhận. Người nhận mở được mà không cần TrekGuard. |
| A3 | Để bảng xem trước mở 61 giây, rồi thử cả hai thao tác xuất nội dung. | Cả hai đều yêu cầu đo lại. Không âm thầm thay đổi điểm đã xem. |
| A4 | Tắt mạng, lấy mẫu có sai số 80 m, xác nhận rồi sao chép. | Có cảnh báo và nội dung chứa giờ đo, sai số, tọa độ. Không thông báo đã gửi. |
| A5 | Từ chối quyền, hủy chia sẻ hoặc đóng bảng hệ thống. | Không tạo SOS, phiên theo dõi hay tin nhắn tự động. Ghi hành trình giữ nguyên. |
| B1 | Người gửi mất mạng 5 phút rồi kết nối lại. | Trang xem báo điểm cũ, sau đó chỉ cập nhật điểm mới nhất. |
| B2 | Dừng ngoại tuyến rồi kết nối lại trước khi hết hạn. | Thu hồi được xử lý trước mọi cập nhật. Mở lại liên kết không lấy được điểm. |
| B3 | Để hết hạn khi điện thoại người gửi đã tắt. | Máy chủ từ chối đọc và ghi. Trang đã mở ẩn ghim khi đến hạn. |

## 6. Câu hỏi cần chốt

1. Ưu tiên hẹn gặp bằng một điểm, người nhà theo dõi từ xa hay cả đoàn nhìn thấy nhau trên bản đồ?
2. Nếu theo dõi trực tiếp, có chấp nhận ai có liên kết cũng xem được trong thời hạn hay bắt buộc người nhận đăng nhập?
3. Có cần tiếp tục cập nhật khi khóa màn hình ngay trong bản đầu? Nếu có, đưa thử nghiệm chạy nền và pin vào điều kiện nghiệm thu.
