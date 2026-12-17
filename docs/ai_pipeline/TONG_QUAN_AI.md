# Báo cáo tổng quan chức năng AI của TrekGuard

**Ngày kiểm tra 17/12/2026**

TrekGuard hỗ trợ người đi bộ đường dài tra cứu sơ cứu ngay cả khi mất sóng. Tab **Sơ cứu AI** nhận diện triệu chứng và tìm hướng dẫn trên thiết bị. Tab **AI** cho phép hỏi thêm về chuyến đi qua Groq. Hai nguồn có nhãn riêng để người dùng phân biệt nội dung cẩm nang với câu trả lời do mô hình ngôn ngữ tạo ra.

## 1. Sơ cứu AI trên thiết bị

Màn hình **Sơ cứu AI** tra cứu 36 hướng dẫn tiếng Việt, trong đó 16 mục có cờ nguy hiểm. Người dùng nhập tình huống, kiểm tra các nhãn Có hoặc Không, bổ sung bối cảnh còn thiếu rồi xác nhận. Khi chưa đủ thông tin, người dùng có thể chọn thủ công hoặc mở toàn bộ cẩm nang bằng biểu tượng sách. Hướng dẫn, cảnh báo và các bước được đọc từ tệp đóng gói trong ứng dụng.

- `FirstAidAiService` dùng một isolate cho từ điển, TF-IDF và xếp hạng. Dịch vụ chỉ khởi động isolate ONNX khi còn mệnh đề chưa được nhận diện. Nếu ONNX gặp lỗi, ứng dụng giữ kết quả hai tầng đầu.
- Bộ trích xuất xử lý 68 triệu chứng và 10 bối cảnh. Bộ xếp hạng dùng các nhãn đã xác nhận và trả tối đa 5 gợi ý. Điểm xếp hạng không phải xác suất chẩn đoán.
- Trên Windows, Flutter chạy ONNX INT8 với 242 câu kiểm thử đạt precision **89,39%**, recall **89,05%** và F1 **89,22%**. Recall còn dưới mục tiêu 90%. Kết quả xếp hạng 180/180 sử dụng nhãn có sẵn, chưa đo độ chính xác từ câu tự do tới hướng dẫn cuối cùng.

Xem [Quy trình tạo và đánh giá model local](QUY_TRINH_TAO_MODEL_LOCAL.mod) để đối chiếu số liệu, điều kiện thử và các giới hạn trước khi triển khai.

## 2. Trợ lý AI chạy song song Groq và model local

**Cách dùng.** Mặc định, tab **AI** chỉ tra cứu trên máy. Chọn **Bật Groq**, nhập khóa cá nhân, đọc phạm vi chia sẻ và chọn **Bật cho phiên này**. Khi có mạng, nhãn **Trên máy + Groq** cho biết câu hỏi tiếp theo sẽ đi tới cả hai nguồn. Chọn **Cài đặt Groq → Tắt Groq** để trở về chế độ cục bộ.

| Tình huống | Ứng dụng xử lý |
|---|---|
| Chưa bật Groq hoặc mất mạng | Chạy local. Câu hỏi cũ không tự gửi khi có mạng trở lại. |
| Đã bật Groq và có kết nối | Khởi chạy hai tác vụ, cập nhật riêng từng kết quả. Trả lời đến sau không thay thế nguồn đã hiện. |
| Gợi ý khớp ít nhất hai nhãn hiện diện, trong đó có một nhãn thuộc mức `very_common` | Hiện thẻ gợi ý và nút **Kiểm tra triệu chứng** để mở lại mô tả trong Sơ cứu AI. |
| Không có kết quả phù hợp | Giữ mô tả và cho phép bổ sung triệu chứng thủ công. Groq vẫn có thể trả lời câu hỏi về chuyến đi. |
| Groq từ chối khóa, hết hạn mức hoặc quá 12 giây | Báo riêng tình trạng Groq. Giữ gợi ý trên máy. |
| Local lỗi hoặc vượt 20 giây | Cho mở cẩm nang, giữ câu trả lời Groq nếu có. |
| Dừng chờ, xóa lịch sử hoặc đóng trang | Hủy chờ phản hồi, hủy yêu cầu HTTP còn chạy và bỏ qua kết quả muộn. Model local có thể hoàn tất phép tính đã bắt đầu. |

**Luồng dữ liệu.** `AiAssistantBlocHandler` giữ hội thoại trong bộ nhớ của trang. `AiAssistantRepositoryImpl` phát kết quả qua stream. `AiLocalDatasourceImpl` dùng chung dịch vụ với Sơ cứu AI. `AiRemoteDatasourceImpl` dùng Dio gọi [Groq Chat Completions](https://console.groq.com/docs/text-chat) với model mặc định [openai/gpt-oss-120b](https://console.groq.com/docs/models). Mỗi lần gọi chỉ gửi chỉ dẫn hệ thống và câu hỏi mới. Ứng dụng không tự đính kèm lịch sử, GPS hoặc kết quả local. Dừng hay xóa ở máy không thu hồi được nội dung đã gửi.

**Giới hạn.** Groq nhận chỉ dẫn trả lời ngắn bằng tiếng Việt, tập trung vào trekking và hỏi rõ triệu chứng thay vì đưa ra chẩn đoán. Đầu ra có thể sai. Ứng dụng chưa cấp cho LLM nguồn thời tiết trực tiếp. Nội dung cẩm nang còn chờ chuyên gia y tế thẩm định.

## 3. Kiểm thử ngày 17/12/2026

| Phạm vi | Kết quả |
|---|---|
| Flutter trên Windows | Đạt 35/35 kiểm thử, gồm khởi động ứng dụng, giao diện, ONNX INT8 và 100 câu đối chiếu Python–Dart. |
| Chat với Groq | Dùng phản hồi giả lập để kiểm tra hai thứ tự trả lời, lỗi kết nối, giới hạn API, thời gian chờ, thao tác dừng, xóa và bật Groq trên giao diện. Các lần gọi trực tiếp đến Groq được kiểm tra riêng ở mục 4. |
| APK debug | Chữ ký hợp lệ, 9 tệp model và dữ liệu có SHA-256 khớp bản gốc. Tệp môi trường, script Python và tập kiểm thử không nằm trong APK. |
| Android x86_64, máy ảo dùng trang nhớ 16 KB | ONNX Runtime đã nạp. Từ ví dụ rắn cắn trong chat, ứng dụng chuyển đúng mô tả sang Sơ cứu AI, hiển thị 3 nhãn để xác nhận và mở được hướng dẫn có cảnh báo. |
| Khởi động lại sau khi tắt Wi-Fi và dữ liệu di động | Chat báo ngoại tuyến. Câu mẫu về mắt cá chân trả về gợi ý trong cẩm nang. Với mô tả không khớp, ứng dụng đưa ra lựa chọn thủ công. |

**Khả năng tương thích.** Thư viện ARM đi kèm gói Dart chỉ hỗ trợ căn chỉnh 4 KB. Lần thử đầu trên máy ảo 16 KB đã kích hoạt dự phòng từ điển và TF-IDF. Bản sửa dùng [ONNX Runtime Android 1.23.2](https://central.sonatype.com/artifact/com.microsoft.onnxruntime/onnxruntime-android/1.23.2) từ Maven Central và giữ nguyên giao diện Dart. Hai thư viện ARM64 và x86_64 trong APK đều có các đoạn ELF căn chỉnh 16 KB. Cần kiểm tra thêm trên điện thoại thật và iOS.

## 4. Kiểm tra Groq bằng khóa của dự án

API danh sách model phản hồi HTTP 200 và trả về 11 model đang hoạt động. Bốn model chat được gọi trực tiếp qua API với yêu cầu trả lời đúng cụm “Sẵn sàng”. Mỗi model được thử một lần.

| Model | HTTP | Thời gian | Đúng cụm từ |
|---|---|---:|---|
| `openai/gpt-oss-120b` | 200 | 0,78 giây | Có |
| `qwen/qwen3.8-27b` | 200 | 0,24 giây | Có |
| `openai/gpt-oss-20b` | 200 | 0,72 giây | Có |
| `allam-2-7b` | 200 | 0,25 giây | Không |

Kết quả xác nhận quyền gọi API tại thời điểm thử. Một câu ngắn chưa đủ để so sánh tốc độ hoặc chất lượng tiếng Việt. Bảy model chuyên dụng còn lại chỉ được kiểm tra qua danh sách. Chưa thử toàn bộ luồng từ giao diện Android tới Groq thật.

## 5. Cấu hình và phạm vi triển khai

- [Cài đặt ứng dụng](../../README.md) và lấy tệp ONNX qua Git LFS. Phần sơ cứu dùng được khi chưa cấu hình Supabase hoặc Groq.
- Khóa nhập trên giao diện chỉ tồn tại trong phiên chat. Khi phát triển, có thể dùng `GROQ_API_KEY` và `GROQ_MODEL` trong `.env` với `flutter run --dart-define-from-file=.env`. Không commit khóa hoặc phân phối bản debug chứa khóa.
- Trước khi phát hành, cần bổ sung câu mẫu, rà soát các trường hợp phủ định, thẩm định cẩm nang và đo độ trễ trên điện thoại thật.
