**TRƯỜNG ĐẠI HỌC CÔNG NGHỆ THÔNG TIN VÀ TRUYỀN THÔNG VIỆT - HÀN**  
**KHOA KHOA HỌC MÁY TÍNH**

## ĐỒ ÁN HỌC PHẦN PHÁT TRIỂN ỨNG DỤNG DI ĐỘNG ĐA NỀN TẢNG

# XÂY DỰNG ỨNG DỤNG TREKGUARD AI HỖ TRỢ TRA CỨU SƠ CỨU VÀ ĐỊNH VỊ NGOẠI TUYẾN KHI ĐI TREKKING

**Sinh viên thực hiện**  
Phan Đình Thắng  
Lê Quốc Trí – 23IT283  
Phạm Ngọc Long

**Giảng viên hướng dẫn**  
TS. Nguyễn Thanh Tuấn

Đà Nẵng, tháng 12 năm 2026

<a id="m0"></a>

## NHẬN XÉT CỦA GIẢNG VIÊN HƯỚNG DẪN

…………………………………………………………………………………………………………

…………………………………………………………………………………………………………

…………………………………………………………………………………………………………

…………………………………………………………………………………………………………

…………………………………………………………………………………………………………

**Giảng viên hướng dẫn**

<a id="m2"></a>

## LỜI CẢM ƠN

Trong quá trình thực hiện đồ án học phần Phát triển ứng dụng di động đa nền tảng, chúng em đã có cơ hội vận dụng những kiến thức về lập trình di động, cơ sở dữ liệu và trí tuệ nhân tạo để xây dựng ứng dụng TrekGuard AI.

Chúng em xin chân thành cảm ơn quý thầy cô Khoa Khoa học Máy tính, Trường Đại học Công nghệ Thông tin và Truyền thông Việt – Hàn đã trang bị cho chúng em nền tảng kiến thức cần thiết để thực hiện đề tài. Đặc biệt, chúng em xin gửi lời cảm ơn đến thầy TS. Nguyễn Thanh Tuấn đã hướng dẫn chúng em trong quá trình thực hiện đồ án.

Khi xây dựng các chức năng tra cứu ngoại tuyến và theo dõi hành trình, chúng em nhận thấy khoảng cách giữa kết quả kiểm thử trên máy tính và trải nghiệm trên điện thoại ngoài thực địa. Do điều kiện thử nghiệm còn hạn chế, nhóm rất mong nhận được những ý kiến đóng góp của quý thầy cô để hoàn thiện ứng dụng.

Chúng em xin chân thành cảm ơn!

**Sinh viên thực hiện**  
Phan Đình Thắng  
Lê Quốc Trí  
Phạm Ngọc Long

## MỤC LỤC

- [NHẬN XÉT CỦA GIẢNG VIÊN HƯỚNG DẪN](#m0)
- [LỜI CẢM ƠN](#m2)
- [MỞ ĐẦU](#m11)
  - [1. Giới thiệu](#m12)
  - [2. Mục tiêu đề tài](#m16)
  - [3. Đối tượng và phương hướng tiếp cận](#m21)
  - [4. Nội dung và kế hoạch thực hiện](#m26)
  - [5. Bố cục báo cáo](#m32)
- [CHƯƠNG 1. TỔNG QUAN VỀ ỨNG DỤNG](#m34)
  - [1.1 Chức năng ứng dụng](#m35)
  - [1.2 Yêu cầu đặt ra](#m53)
  - [1.3 Kết luận](#m64)
- [CHƯƠNG 2. PHÂN TÍCH VÀ THIẾT KẾ HỆ THỐNG](#m66)
  - [2.1 Phân tích yêu cầu](#m67)
  - [2.2 Phân tích và thiết kế hệ thống](#m88)
  - [2.3 Kết luận](#m142)
- [CHƯƠNG 3. XÂY DỰNG ỨNG DỤNG](#m144)
  - [3.1 Lựa chọn công nghệ](#m145)
  - [3.2 Kiến trúc ứng dụng](#m158)
  - [3.3 Xây dựng chức năng tra cứu sơ cứu bằng trí tuệ nhân tạo](#m182)
  - [3.4 Xây dựng bản đồ và lưu trữ dữ liệu hành trình](#m227)
  - [3.5 Kết quả ứng dụng và đánh giá](#m251)
- [KẾT LUẬN](#m303)
  - [1. Kết quả đạt được](#m304)
  - [2. Hạn chế](#m311)
  - [3. Hướng nghiên cứu](#m318)
- [TÀI LIỆU THAM KHẢO](#m325)

## MỤC LỤC BẢNG

- [Bảng 1. Kế hoạch thực hiện đề tài](#m31)
- [Bảng 2. Các thành phần hiển thị trên bản đồ](#m39)
- [Bảng 3. So sánh các phương án tra cứu](#m46)
- [Bảng 4. Câu hỏi đánh giá các chức năng chính](#m56)
- [Bảng 5. Hành trình của người sử dụng](#m70)
- [Bảng 6. Các yêu cầu chức năng và tiêu chí chấp nhận](#m77)
- [Bảng 7. Chỉ số chất lượng cần theo dõi](#m83)
- [Bảng 8. Đặc tả ca sử dụng UC01 – Tải bản đồ ngoại tuyến](#m94)
- [Bảng 9. Đặc tả ca sử dụng UC02 – Theo dõi tuyến GPX](#m95)
- [Bảng 10. Đặc tả ca sử dụng UC03 – Tra cứu theo mô tả tiếng Việt](#m96)
- [Bảng 11. Đặc tả ca sử dụng UC04 – Duyệt cẩm nang](#m97)
- [Bảng 12. Đặc tả ca sử dụng UC05 – Trao đổi với trợ lý trực tuyến](#m98)
- [Bảng 13. Chức năng của các thẻ điều hướng](#m119)
- [Bảng 14. Phản hồi giao diện khi gặp lỗi](#m127)
- [Bảng 15. Các bảng trong cơ sở dữ liệu cục bộ](#m134)
- [Bảng 16. Trách nhiệm của các lớp trong ứng dụng](#m161)
- [Bảng 17. Các bước xử lý một lượt tra cứu](#m172)
- [Bảng 18. Điều kiện sử dụng các dịch vụ](#m178)
- [Bảng 19. Cấu trúc và quy mô kho tri thức](#m185)
- [Bảng 20. Ba tầng nhận dạng dấu hiệu](#m196)
- [Bảng 21. Trọng số và mức đóng góp của từng nhóm liên kết](#m202)
- [Bảng 22. Kích thước các thành phần phục vụ suy luận](#m213)
- [Bảng 23. Điều kiện xử lý phản hồi của trợ lý](#m222)
- [Bảng 24. Số ảnh trong từng gói theo mức thu phóng](#m230)
- [Bảng 25. Ví dụ theo dõi chuỗi vị trí so với tuyến](#m239)
- [Bảng 26. Hiện trạng xử lý các nhóm bản ghi trong SyncService](#m246)
- [Bảng 27. Phạm vi của từng nguồn bằng chứng](#m254)
- [Bảng 28. Thống kê hai tập dữ liệu văn bản](#m261)
- [Bảng 29. Chỉ số trích xuất được lưu trong manifest](#m269)
- [Bảng 30. Thời gian xử lý một lượt 180 bộ nhãn](#m280)
- [Bảng 31. Kết quả chạy kiểm thử trên môi trường hiện tại](#m289)
- [Bảng 32. Các kịch bản cần kiểm tra trên điện thoại](#m297)
- [Bảng 33. Tổng hợp kết quả và phạm vi đã kiểm tra](#m306)
- [Bảng 34. Ưu tiên hoàn thiện và tiêu chí đánh giá](#m320)

## MỤC LỤC HÌNH ẢNH

- [Hình 1. Bối cảnh hệ thống và các dịch vụ phụ thuộc](#m51)
- [Hình 2. Các ca sử dụng chính và tác nhân hỗ trợ](#m90)
- [Hình 3. Biểu đồ lớp của phân hệ sơ cứu](#m100)
- [Hình 4. Trình tự xác nhận dấu hiệu và mở hướng dẫn](#m103)
- [Hình 5. Gửi câu hỏi, hủy và loại phản hồi đến muộn](#m105)
- [Hình 6. Trình tự đồng bộ đang có trong SyncService](#m107)
- [Hình 7. Luồng sử dụng từ chuẩn bị đến kết thúc chuyến đi](#m110)
- [Hình 8. Vòng đời gói bản đồ ngoại tuyến](#m112)
- [Hình 9. Máy trạng thái cảnh báo lệch tuyến](#m115)
- [Hình 10. Cấu trúc màn hình và đường truy cập](#m124)
- [Hình 11. Mô hình thực thể và quan hệ trong Drift](#m138)
- [Hình 12. Quan hệ giữa các tệp tri thức](#m140)
- [Hình 13. Phụ thuộc giữa các lớp trong mô-đun sơ cứu](#m165)
- [Hình 14. Khởi động khi dịch vụ trực tuyến chưa sẵn sàng](#m168)
- [Hình 15. Lựa chọn tầng trích xuất và xử lý khi mô hình lỗi](#m192)
- [Hình 16. Điều kiện xếp hạng ở chế độ lọc mặc định](#m209)
- [Hình 17. Hai phép đánh giá với đầu vào khác nhau](#m276)

<a id="m11"></a>

## MỞ ĐẦU

<a id="m12"></a>

### 1. Giới thiệu

Khi tổ chức một chuyến trekking, người tham gia thường xem trước bản đồ, lưu lại tuyến đường và chuẩn bị các thông tin cần thiết cho chuyến đi. Tuy nhiên, một tuyến đã xem trên điện thoại lúc còn kết nối Internet có thể bị thiếu bản đồ nền khi người dùng đi sang khu vực khác. Tương tự, một tài liệu được lưu dưới dạng liên kết sẽ khó truy cập nếu tại vị trí cần tra cứu không có sóng di động.

Từ tình huống trên, nhóm chúng em lựa chọn đề tài “Xây dựng ứng dụng TrekGuard AI hỗ trợ tra cứu sơ cứu và định vị ngoại tuyến khi đi trekking”. Nhóm tập trung vào hai công việc có thể chuẩn bị trước chuyến đi. Công việc thứ nhất là lưu dữ liệu bản đồ theo khu vực và đọc tuyến đường từ tệp GPX. Công việc thứ hai là đưa danh mục hướng dẫn cùng bộ tìm kiếm tiếng Việt vào điện thoại.

Trong ứng dụng, người dùng có thể nhập mô tả, xem lại các dấu hiệu được nhận dạng và thay đổi lựa chọn trước khi mở tài liệu. Các hướng dẫn hiện có đều cần được thẩm định chuyên môn trước khi phát hành. Vì vậy, nhóm đánh giá khả năng tìm và hiển thị đúng tài liệu trong phạm vi đồ án phần mềm.

<a id="m16"></a>

### 2. Mục tiêu đề tài

Mục tiêu chung của đề tài là xây dựng ứng dụng di động bằng Flutter cho phép người dùng chuẩn bị dữ liệu trước chuyến đi, theo dõi tuyến và tra cứu thông tin khi kết nối Internet gián đoạn.

Về điều hướng, nhóm đặt mục tiêu đọc được tệp GPX, đối chiếu vị trí với đoạn gần nhất trên tuyến và hạn chế cảnh báo sai do các bản đo có độ chính xác thấp.

Về tra cứu, nhóm xây dựng cơ chế nhận dạng dấu hiệu tiếng Việt, xử lý các cụm từ phủ định và xếp hạng tài liệu theo lựa chọn đã xác nhận. Người dùng vẫn có thể mở cẩm nang trực tiếp khi mô tả chưa rõ.

Về đánh giá, nhóm kiểm tra dữ liệu đóng gói, chạy thử thuật toán xếp hạng với các trường hợp đã gắn nhãn và đối chiếu kết quả kiểm thử Flutter với từng yêu cầu chức năng.

<a id="m21"></a>

### 3. Đối tượng và phương hướng tiếp cận

<a id="m22"></a>

#### a. Đối tượng sử dụng

Đối tượng chính là người đi trekking theo tuyến đã chuẩn bị. Người đi cùng có thể sử dụng chung thiết bị để tra cứu tài liệu trong lúc một hành trình đang được ghi. Với người tổ chức chuyến đi, nhu cầu chính trước khi khởi hành là kiểm tra tệp tuyến, vùng bản đồ và khả năng mở lại dữ liệu khi tắt mạng.

<a id="m24"></a>

#### b. Phương hướng tiếp cận

Nhóm chia chuyến đi thành các giai đoạn chuẩn bị, di chuyển, tạm dừng và kết thúc. Ở mỗi giai đoạn, nhóm xác định dữ liệu nào có thể lưu sẵn, dữ liệu nào phải nhận từ cảm biến và tác vụ nào cần máy chủ. Từ đó, nhóm đặc tả ca sử dụng, thiết kế giao diện và xây dựng từng phân hệ. Các thành phần xử lý văn bản, xếp hạng và phát hiện lệch tuyến được xem xét riêng để dễ xác định nguyên nhân khi kết quả sai.

<a id="m26"></a>

### 4. Nội dung và kế hoạch thực hiện

<a id="m27"></a>

#### a. Nội dung thực hiện

Các nội dung chính gồm phân tích yêu cầu, thiết kế cơ sở dữ liệu, tổ chức mã nguồn theo chức năng, tích hợp mô hình xử lý tiếng Việt và xây dựng chức năng điều hướng. Phần kiểm thử tập trung vào các trường hợp thiếu kết nối, thiếu dữ kiện, tín hiệu định vị không ổn định và phản hồi từ xa đến muộn.

<a id="m29"></a>

#### b. Kế hoạch thực hiện

Nhóm phân chia công việc theo kế hoạch bảy tuần trong tài liệu phân công của dự án. Bảng dưới đây tổng hợp các đầu việc dự kiến theo từng giai đoạn. Kết quả thực hiện được đánh giá riêng tại chương 3.

<a id="m31"></a>

**Bảng 1. Kế hoạch thực hiện đề tài**

| Thời gian | Nội dung công việc |
| --- | --- |
| Tuần 1 | Phân tích yêu cầu, chuẩn bị dự án Flutter và lược đồ lưu trữ. |
| Tuần 2 | Tổ chức kho dữ liệu, bộ tách từ và các thành phần dùng chung. |
| Tuần 3 | Tích hợp tra cứu trên thiết bị và thử nghiệm trợ lý trực tuyến. |
| Tuần 4 | Thiết kế chức năng tải, lưu và quản lý gói bản đồ. |
| Tuần 5 | Xử lý vị trí, ghi hành trình và kiểm tra độ lệch so với GPX. |
| Tuần 6 | Tích hợp các màn hình, đối chiếu dữ liệu và kiểm thử các trường hợp lỗi. |
| Tuần 7 | Tổng hợp kết quả, hoàn thiện báo cáo và chuẩn bị kịch bản bảo vệ. |

<a id="m32"></a>

### 5. Bố cục báo cáo

Chương 1 giới thiệu chức năng, phạm vi và các yêu cầu đặt ra cho TrekGuard AI. Chương 2 trình bày phân tích và thiết kế hệ thống thông qua các ca sử dụng, biểu đồ, giao diện và cơ sở dữ liệu. Chương 3 trình bày công nghệ, kiến trúc ứng dụng, quá trình xây dựng từng chức năng và kết quả kiểm thử. Phần kết luận tổng hợp kết quả đạt được, hạn chế và hướng nghiên cứu tiếp theo.

<a id="m34"></a>

## CHƯƠNG 1. TỔNG QUAN VỀ ỨNG DỤNG

<a id="m35"></a>

### 1.1 Chức năng ứng dụng

<a id="m36"></a>

#### 1.1.1 Chuẩn bị bản đồ và theo dõi hành trình

Một nhóm xuất phát từ Đà Nẵng đã xem tuyến trên điện thoại khi còn ở điểm tập kết. Đến ngã rẽ, kết nối dữ liệu bị gián đoạn. Màn hình vẫn có thể hiện chấm vị trí nhưng phần bản đồ vừa kéo sang chưa từng được tải. Trong tình huống giả định này, việc từng nhìn thấy bản đồ ở điểm xuất phát chưa đủ để bảo đảm người dùng xem được toàn tuyến.

**Ba loại dữ liệu trên cùng một màn hình**

<a id="m39"></a>

**Bảng 2. Các thành phần hiển thị trên bản đồ**

| Thành phần | Câu hỏi cần trả lời | Điều kiện sử dụng |
| --- | --- | --- |
| Vị trí GPS | Máy đang ghi nhận tọa độ nào? | Quyền vị trí và bản đo còn giá trị. |
| Bản đồ nền | Xung quanh có địa vật nào? | Có ảnh bản đồ đúng vùng và mức thu phóng. |
| Tuyến GPX | Đường dự kiến chạy qua đâu? | Tệp có hình học hợp lệ và đã được nạp. |

Nếu thiếu đường dự kiến, ứng dụng vẫn có thể ghi các điểm đã đi. Nếu thiếu bản đo mới, đường GPX vẫn có thể hiển thị nhưng khoảng cách từ người dùng tới tuyến cần được xem là chưa xác định. Phân tách ba trạng thái này giúp tránh việc giao diện có vẻ đầy đủ chỉ vì còn giữ một tọa độ cũ.

**Từ sự cố kết nối đến yêu cầu thiết kế**

Với sơ cứu, lỗi tương tự xuất hiện khi người dùng nhìn thấy ô nhập nhưng thao tác tìm kiếm lại phụ thuộc máy chủ. Nhóm chọn đặt dữ liệu tra cứu và các thành phần xử lý cốt lõi trong gói ứng dụng. Đổi lại, dung lượng cài đặt tăng và mỗi lần cập nhật nội dung cần kiểm tra tính tương thích với chỉ mục tìm kiếm.

<a id="m43"></a>

#### 1.1.2 Tra cứu sơ cứu và trao đổi với trợ lý

Đồ án tập trung vào người đi bộ theo tuyến đã chuẩn bị và thành viên hỗ trợ tra cứu trong nhóm. Hai vai trò có thể do cùng một người đảm nhiệm. Khi đang đi, họ cần biết trạng thái định vị ngay trên bản đồ. Khi dừng lại hỗ trợ người khác, họ cần kiểm tra thông tin vừa nhập và mở lại tài liệu liên quan.

**Lựa chọn phương án tra cứu**

<a id="m46"></a>

**Bảng 3. So sánh các phương án tra cứu**

| Phương án | Ưu điểm | Chi phí và giới hạn |
| --- | --- | --- |
| Danh mục tĩnh | Đọc trực tiếp, dễ kiểm tra nội dung. | Người dùng phải biết nên mở mục nào. |
| Tìm bằng mô tả tại máy | Dùng được cách nói tự nhiên và cho phép sửa nhãn. | Phụ thuộc vốn từ, dữ liệu và tài nguyên máy. |
| Trò chuyện qua mạng | Phù hợp với câu hỏi mở về chuyến đi. | Cần kết nối, cấu hình dịch vụ và kiểm soát dữ liệu gửi đi. |

Nhóm duy trì cả danh mục và tìm kiếm. Khi một câu có nhiều cách hiểu, người dùng vẫn có đường đi trực tiếp tới tài liệu. Trợ lý mạng được đặt ở thẻ riêng để việc dịch vụ ngừng phản hồi không chặn luồng đọc.

**Ranh giới của phiên bản khảo sát**

Báo cáo lấy mã nguồn tại commit 7863666 làm mốc. Dự án có cấu trúc Android và iOS trên nền Flutter. Độ tương đương giữa hai nền tảng còn cần thử bằng bản cài trên từng hệ điều hành. Các tính năng phụ thuộc cảm biến, dịch vụ hệ thống và thư viện suy luận gốc cần được kiểm tra riêng.

Phạm vi hiện tại chưa bao gồm vận hành trung tâm tiếp nhận cứu nạn, xác nhận chuyên môn cho nội dung y tế hoặc cam kết độ phủ bản đồ ngoài các vùng đã chuẩn bị.

<a id="m51"></a>

```mermaid
flowchart LR
    U["Người đi trekking"] --> A["TrekGuard AI"]
    G["Cảm biến vị trí"] --> A
    P["Tệp GPX đã chọn"] --> A
    subgraph Device["Bộ nhớ thiết bị"]
        K["Dữ liệu sơ cứu và mô hình"]
        D[("SQLite")]
        T["Ảnh bản đồ đã tải"]
    end
    K --> A
    A <--> D
    T --> A
    subgraph Net["Dịch vụ cần mạng"]
        S["Supabase"]
        M["Máy chủ bản đồ"]
        C["Groq"]
    end
    A -->|Gửi bản ghi| S
    M -->|Tải trước| T
    A <-->|Câu hỏi và phản hồi| C
```

*Hình 1. Bối cảnh hệ thống và các dịch vụ phụ thuộc*

Các mũi tên bao quanh điện thoại thể hiện hướng trao đổi chính. Mất mạng làm gián đoạn ba dịch vụ bên phải. Khả năng định vị còn phụ thuộc vào quyền và chất lượng tín hiệu trên thiết bị.

<a id="m53"></a>

### 1.2 Yêu cầu đặt ra

<a id="m54"></a>

#### 1.2.1 Yêu cầu chức năng

Mục tiêu của TrekGuard AI là duy trì những thao tác thiết yếu khi chất lượng kết nối thay đổi trong chuyến đi. Đồ án chọn ba đơn vị đánh giá có thể kiểm tra riêng là một lượt tìm hướng dẫn, một chuỗi bản đo vị trí và một lần lưu dữ liệu khi dịch vụ từ xa gián đoạn.

<a id="m56"></a>

**Bảng 4. Câu hỏi đánh giá các chức năng chính**

| Câu hỏi | Cách kiểm tra | Dấu hiệu cần quan sát |
| --- | --- | --- |
| Có thể tra cứu tại máy? | Ngắt mạng và tìm bằng danh mục lẫn văn bản. | Mở được nội dung, có cách sửa nhãn. |
| Khi nào phát cảnh báo? | Đưa chuỗi điểm có khoảng cách và sai số đã biết vào bộ theo dõi. | Chỉ đổi trạng thái khi đủ điều kiện. |
| Dữ liệu có được giữ lại? | Tạo bản ghi khi mất mạng, mở lại rồi kết nối lại. | Phân biệt bản lưu cục bộ với bản đã được máy chủ nhận. |

**Giả thuyết thiết kế**

Tách khâu hiểu câu khỏi khâu xếp hạng giúp định vị lỗi. Chẳng hạn nếu người dùng sửa nhãn rồi nhận đúng hướng dẫn, nguyên nhân cần tìm trước tiên nằm ở khâu nhận dạng hoặc giao diện xác nhận. Nếu nhãn đã đúng nhưng danh sách vẫn sai, có thể kiểm tra ma trận, điều kiện bối cảnh và thứ tự ưu tiên.

**Tiêu chí đánh giá**

Độ phù hợp của kết quả được xem xét song song với khả năng từ chối đưa ra gợi ý khi dữ liệu quá ít. Với điều hướng, số lần cảnh báo sai và thời gian chờ cảnh báo cần được đo cùng nhau. Một cấu hình hoàn toàn im lặng có thể ít báo sai nhưng lại bỏ qua mọi lần rời tuyến.

*Các tiêu chí trên được đối chiếu với bằng chứng và phần còn thiếu trong mục 3.5.*

<a id="m62"></a>

#### 1.2.2 Yêu cầu phi chức năng

Các thao tác mở cẩm nang và đọc vùng bản đồ đã tải cần sử dụng được khi không kết nối Internet. Khi nguồn vị trí bị gián đoạn, giao diện cần phân biệt vị trí cuối cùng với bản đo mới. Với dữ liệu hành trình, mỗi bản ghi cần có định danh nhất quán để có thể đối chiếu sau khi gửi lại.

<a id="m64"></a>

### 1.3 Kết luận

Trong phạm vi đề tài, khả năng làm việc ngoại tuyến phụ thuộc vào việc chuẩn bị đúng dữ liệu cho từng chức năng. Cẩm nang và chỉ mục có thể đi kèm bản cài, còn bản đồ và tuyến đường do người dùng lựa chọn trước chuyến đi. Chương tiếp theo phân tích trách nhiệm của từng thành phần khi một trong các nguồn dữ liệu này bị thiếu.

<a id="m66"></a>

## CHƯƠNG 2. PHÂN TÍCH VÀ THIẾT KẾ HỆ THỐNG

<a id="m67"></a>

### 2.1 Phân tích yêu cầu

<a id="m68"></a>

#### 2.1.1 Yêu cầu người dùng

Nhóm phân tích một chuyến đi theo trình tự thời gian. Cách chia này làm rõ thao tác nào phải hoàn tất khi còn mạng và thao tác nào cần duy trì sau khi mất sóng. Mỗi giai đoạn để lại một trạng thái mà người dùng có thể kiểm tra ở bước tiếp theo.

<a id="m70"></a>

**Bảng 5. Hành trình của người sử dụng**

| Giai đoạn | Việc người dùng thực hiện | Phản hồi cần có |
| --- | --- | --- |
| Trước chuyến đi | Chọn vùng, tải gói và kiểm tra tuyến GPX. | Tên vùng, tiến độ tải, tuyến và chiều dài dự kiến. |
| Bắt đầu | Cấp quyền vị trí, chọn chế độ ghi. | Nguồn vị trí, độ chính xác và trạng thái ghi. |
| Đang đi | So sánh đường thực tế với tuyến đã chọn. | Vị trí hiện thời, cảnh báo khi đủ bằng chứng. |
| Tạm dừng | Tra cứu, sửa dấu hiệu và mở tài liệu. | Danh sách có thể kiểm tra lại. |
| Kết thúc | Dừng ghi, xem lại hành trình. | Phân biệt dữ liệu đã lưu và trạng thái đồng bộ. |

**Tình huống chuyển giao thiết bị**

Người giữ điện thoại có thể đưa máy cho bạn đồng hành để tìm tài liệu trong khi hành trình vẫn đang được ghi. Khi quay về bản đồ, người dùng cần biết phiên ghi có tiếp tục hay đã dừng. Từ đó phát sinh một ca kiểm thử liên màn hình mà thử riêng từng nút bấm khó phát hiện.

**Tiêu chí quan sát**

Người thử bắt đầu ghi, chuyển sang Sơ Cứu, mở chi tiết rồi trở lại Bản Đồ. Cần so sánh mã chuyến đi trước và sau thao tác, kiểm tra dòng thời gian của các điểm cũng như số phiên đang hoạt động. Đây là kịch bản nghiệm thu đề xuất cho thiết bị thật.

<a id="m75"></a>

#### 2.1.2 Yêu cầu chức năng

Mỗi yêu cầu được gắn với một điều kiện đầu vào và một kết quả có thể quan sát. Cách viết này giúp nhóm kiểm tra những trường hợp giao diện nhận thao tác thành công nhưng tầng dữ liệu chưa hoàn thành công việc.

<a id="m77"></a>

**Bảng 6. Các yêu cầu chức năng và tiêu chí chấp nhận**

| Mã | Yêu cầu | Tiêu chí chấp nhận |
| --- | --- | --- |
| FR01 | Tra cứu tài liệu | Không có mạng vẫn mở được danh mục và nội dung đã đóng gói. |
| FR02 | Hiểu mô tả tiếng Việt | Cho phép sửa dấu hiệu trước khi xếp hạng và xử lý trường hợp thiếu dữ kiện. |
| FR03 | Quản lý bản đồ | Chỉ công nhận gói hoàn tất khi đã có dấu hoàn thành. |
| FR04 | Nhập GPX | Đọc được tuyến hợp lệ, không dùng tuyến thiếu hình học để cảnh báo. |
| FR05 | Theo dõi lệch tuyến | Kích hoạt và phục hồi đúng chuỗi bản đo quy định. |
| FR06 | Trợ lý trực tuyến | Có thể hủy yêu cầu và loại bỏ phản hồi đến muộn. |
| FR07 | Lưu và đồng bộ | Trạng thái đã đồng bộ chỉ có căn cứ sau khi máy chủ chấp nhận dữ liệu. |

**Quan hệ phụ thuộc**

FR01 là đường truy cập dự phòng khi FR02 không thu được nhãn phù hợp. FR05 cần tuyến từ FR04 và một chuỗi vị trí đạt yêu cầu. FR03 bổ sung bản đồ nền cho người xem, trong khi phép đo độ lệch chỉ cần tọa độ và đường gấp khúc. Như vậy có thể kiểm thử phép đo mà không phải tải ảnh bản đồ.

Việc tách các yêu cầu cũng giúp xác định mức hoàn thành. Ví dụ, thao tác ghi được vào SQLite đáp ứng phần lưu của FR07. Kết luận về phần đồng bộ cần thêm bằng chứng ở đầu nhận.

<a id="m81"></a>

#### 2.1.3 Yêu cầu phi chức năng

Thiết bị dùng ngoài trời có thể đồng thời chạy bản đồ, nhận cập nhật vị trí và xử lý một mô tả dài. Vì vậy, thời gian phản hồi cần được đo theo từng tác vụ. Chỉ đo thời gian tính điểm sẽ bỏ qua độ trễ đọc tệp, khởi tạo mô hình và dựng giao diện.

<a id="m83"></a>

**Bảng 7. Chỉ số chất lượng cần theo dõi**

| Thuộc tính | Rủi ro | Chỉ số đề xuất |
| --- | --- | --- |
| Khả dụng | Thiếu mạng hoặc dịch vụ chưa cấu hình. | Tỷ lệ hoàn tất tác vụ ở chế độ máy bay. |
| Phản hồi | Nạp mô hình khi người dùng đang thao tác. | Độ trễ lần đầu, trung vị và phân vị 95. |
| Tài nguyên | Dữ liệu bản đồ tăng theo mức zoom. | Dung lượng gói, RAM đỉnh, mức hao pin theo giờ. |
| Riêng tư | Mô tả và vị trí bị đưa vào nhật ký. | Số trường nhạy cảm trong yêu cầu và log kiểm thử. |

**Phân loại dữ liệu theo mục đích**

Nội dung nhập để tìm hướng dẫn tại máy có mục đích khác với tin nhắn gửi cho trợ lý trực tuyến. Giao diện cần diễn đạt rõ thời điểm văn bản rời thiết bị. Đối với nhật ký hành trình, một tập điểm liên tiếp có thể cho thấy thói quen di chuyển, kể cả khi từng điểm không chứa tên người dùng.

**Điều kiện kiểm tra**

Một phép thử phù hợp là sử dụng chuỗi đánh dấu giả trong câu nhập và tuyến mô phỏng riêng. Sau khi thực hiện cùng thao tác ở hai chế độ mạng, nhóm đối chiếu nhật ký ứng dụng và yêu cầu gửi tới máy chủ thử nghiệm. Phương pháp này cho phép phát hiện gửi thừa dữ liệu mà không cần thu thập thông tin của người đi thật.

<a id="m88"></a>

### 2.2 Phân tích và thiết kế hệ thống

<a id="m89"></a>

#### 2.2.1 Biểu đồ ca sử dụng

<a id="m90"></a>

```mermaid
flowchart LR
    U["Người đi trekking"] --> A
    U --> B
    U --> C
    U --> D
    U --> E
    V["Người hỗ trợ"] --> C
    V --> E
    subgraph APP["TrekGuard AI"]
        A(["Tải vùng bản đồ"])
        B(["Ghi hành trình"])
        C(["Tra cứu sơ cứu"])
        D(["Hỏi trợ lý"])
        E(["Mở SOS mô phỏng"])
        F(["Đánh giá lệch tuyến"])
        H(["Xác nhận dấu hiệu"])
        B -. Có GPX .-> F
        C -. Tìm theo mô tả .-> H
    end
    A --> M["Máy chủ ảnh"]
    B --> GPS["Dịch vụ vị trí"]
    D --> G["Groq"]
```

*Hình 2. Các ca sử dụng chính và tác nhân hỗ trợ*

Người đi trekking là tác nhân chính. Người hỗ trợ có thể dùng chung điện thoại để mở cẩm nang. Các đường nét đứt biểu thị phụ thuộc tùy chọn. Màn hình SOS được ghi rõ là mô phỏng.

<a id="m92"></a>

#### 2.2.2 Đặc tả ca sử dụng

Nhóm chọn năm ca sử dụng đại diện cho việc chuẩn bị, di chuyển và tra cứu. Trong mỗi ca, luồng chính mô tả trình tự mong đợi. Luồng ngoại lệ là căn cứ xây dựng kịch bản kiểm thử.

<a id="m94"></a>

**Bảng 8. Đặc tả ca sử dụng UC01 – Tải bản đồ ngoại tuyến**

| Thuộc tính | Mô tả chi tiết |
| --- | --- |
| Tên ca sử dụng | Tải bản đồ ngoại tuyến |
| Tác nhân chính | Người đi trekking |
| Mục đích | Lưu ảnh bản đồ để mở lại khi mất kết nối. |
| Tiền điều kiện | Thiết bị có mạng, còn dung lượng và truy cập được máy chủ ảnh. |
| Luồng sự kiện chính | Mở quản lý bản đồ, chọn vùng và bắt đầu tải. Ứng dụng duyệt danh sách ảnh, cập nhật tiến độ và ghi dấu hoàn thành khi đã tải xong. |
| Luồng ngoại lệ | Nếu người dùng hủy hoặc nhận ảnh rỗng, quá trình kết thúc. Khi thử lại, ứng dụng kiểm tra các tệp đã có. |

<a id="m95"></a>

**Bảng 9. Đặc tả ca sử dụng UC02 – Theo dõi tuyến GPX**

| Thuộc tính | Mô tả chi tiết |
| --- | --- |
| Tên ca sử dụng | Theo dõi tuyến GPX |
| Tác nhân chính | Người đi trekking |
| Mục đích | Nhận biết khi vị trí rời khỏi tuyến dự kiến. |
| Tiền điều kiện | Có tuyến hợp lệ, đang ghi hành trình và đã cấp quyền vị trí. |
| Luồng sự kiện chính | Ứng dụng nhận bản đo, kiểm tra sai số và tính khoảng cách tới đoạn gần nhất. Sau ba lần hợp lệ liên tiếp trên 30 m, ứng dụng chuyển sang cảnh báo. |
| Luồng ngoại lệ | Bản đo thiếu tin cậy làm gián đoạn chuỗi. Khi bỏ tuyến hoặc dừng ghi, hệ thống đặt lại bộ theo dõi. |

<a id="m96"></a>

**Bảng 10. Đặc tả ca sử dụng UC03 – Tra cứu theo mô tả tiếng Việt**

| Thuộc tính | Mô tả chi tiết |
| --- | --- |
| Tên ca sử dụng | Tra cứu theo mô tả tiếng Việt |
| Tác nhân chính | Người đi trekking hoặc người hỗ trợ |
| Mục đích | Tìm tài liệu theo các dấu hiệu đã kiểm tra. |
| Tiền điều kiện | Ứng dụng đọc được dữ liệu đóng gói. |
| Luồng sự kiện chính | Người dùng nhập mô tả, kiểm tra các dấu hiệu, sửa lựa chọn và xác nhận. Ứng dụng xếp hạng rồi hiển thị các mục phù hợp để mở chi tiết. |
| Luồng ngoại lệ | Nếu không tìm được mục phù hợp, người dùng sửa lựa chọn hoặc mở cẩm nang. Khi mô hình ngữ nghĩa lỗi, dịch vụ giữ kết quả cơ bản. |

<a id="m97"></a>

**Bảng 11. Đặc tả ca sử dụng UC04 – Duyệt cẩm nang**

| Thuộc tính | Mô tả chi tiết |
| --- | --- |
| Tên ca sử dụng | Duyệt cẩm nang |
| Tác nhân chính | Người hỗ trợ |
| Mục đích | Mở một tài liệu đã biết mà không cần phân tích câu. |
| Tiền điều kiện | Có dữ liệu hướng dẫn cục bộ. |
| Luồng sự kiện chính | Mở Sơ Cứu, chọn danh mục, tìm tên và mở trang chi tiết. Người dùng có thể yêu cầu đọc văn bản và dừng đọc. |
| Luồng ngoại lệ | Khi giọng tiếng Việt chưa sẵn sàng, người dùng đọc nội dung chữ. Nếu thiếu dữ liệu, cần thông báo lỗi tải tài liệu. |

<a id="m98"></a>

**Bảng 12. Đặc tả ca sử dụng UC05 – Trao đổi với trợ lý trực tuyến**

| Thuộc tính | Mô tả chi tiết |
| --- | --- |
| Tên ca sử dụng | Trao đổi với trợ lý trực tuyến |
| Tác nhân chính | Người đi trekking |
| Mục đích | Đặt câu hỏi về việc chuẩn bị chuyến đi. |
| Tiền điều kiện | Có kết nối và cấu hình dịch vụ hợp lệ. |
| Luồng sự kiện chính | Người dùng nhập câu hỏi. Hệ thống gửi yêu cầu, kiểm tra phản hồi đầy đủ rồi hiển thị câu trả lời trong lượt hiện tại. |
| Luồng ngoại lệ | Nếu quá hạn, ứng dụng hủy yêu cầu. Khi người dùng xóa hội thoại, phản hồi cũ phải bị loại bỏ. |

<a id="m99"></a>

#### 2.2.3 Biểu đồ lớp

<a id="m100"></a>

```mermaid
classDiagram
    class FirstAidBlocHandler {
        +FirstAidAiService service
        +GetAllFirstAidGuidesUseCase getAllGuidesUseCase
    }
    class FirstAidAiService {
        +extract(text)
        +rank(confirmed)
        +dispose()
    }
    class GetAllFirstAidGuidesUseCase {
        +call(params)
    }
    class FirstAidRepository {
        <<interface>>
        +getAllGuides()
        +getGuideById(id)
        +searchGuides(query)
    }
    class FirstAidRepositoryImpl {
        +getAllGuides()
        +getGuideById(id)
        +searchGuides(query)
    }
    class FirstAidLocalDatasource {
        +getAllGuides()
        +getGuideById(id)
        +searchGuides(query)
    }
    FirstAidBlocHandler --> FirstAidAiService
    FirstAidBlocHandler --> GetAllFirstAidGuidesUseCase
    GetAllFirstAidGuidesUseCase --> FirstAidRepository
    FirstAidRepository <|.. FirstAidRepositoryImpl
    FirstAidRepositoryImpl --> FirstAidLocalDatasource
```

*Hình 3. Biểu đồ lớp của phân hệ sơ cứu*

FirstAidBlocHandler tiếp nhận sự kiện giao diện. Khi duyệt danh mục, bộ xử lý sử dụng GetAllFirstAidGuidesUseCase qua hợp đồng FirstAidRepository. Khi người dùng nhập mô tả, bộ xử lý gọi FirstAidAiService để trích xuất và xếp hạng. Sơ đồ lược bớt các phương thức không tham gia hai luồng trên.

<a id="m102"></a>

#### 2.2.4 Biểu đồ tuần tự

<a id="m103"></a>

```mermaid
sequenceDiagram
    actor U as Người dùng
    participant P as Trang sơ cứu
    participant B as BLoC
    participant S as FirstAidAiService
    U->>P: Nhập mô tả hoặc chọn tay
    P->>B: PredictFromSymptomsEvent
    B-->>P: FirstAidLoading
    opt Có văn bản
        B->>S: extract
        S-->>B: Nhãn và trạng thái phủ định
    end
    B->>S: Đọc catalog
    S-->>B: Danh mục dấu hiệu
    B-->>P: ReviewSymptoms
    U->>P: Sửa và xác nhận lựa chọn
    P->>B: ConfirmSymptoms
    B->>S: rank
    alt Xếp hạng thành công
        S-->>B: Danh sách hướng dẫn
        B-->>P: FirstAidLoaded
        P-->>U: Hiển thị kết quả hoặc danh sách rỗng
    else Lỗi xếp hạng
        B-->>P: FirstAidError
        P-->>U: Đề nghị mở cẩm nang
    end
```

*Hình 4. Trình tự xác nhận dấu hiệu và mở hướng dẫn*

Khi chuỗi nhập rỗng, bộ xử lý vẫn lấy danh mục để người dùng chọn thủ công. Lỗi phân tích và lỗi xếp hạng có thông báo riêng. Cả hai đều cho phép người dùng chuyển sang cẩm nang.

<a id="m105"></a>

```mermaid
sequenceDiagram
    actor U as Người dùng
    participant P as Trang AI
    participant B as Bộ xử lý hội thoại
    participant D as Nguồn dữ liệu
    participant G as Groq
    U->>P: Gửi câu hỏi
    P->>B: Yêu cầu trả lời
    B->>D: Chuyển nội dung và thông tin hủy
    alt Thiếu khóa
        D-->>B: Báo thiếu cấu hình
        B-->>P: Hiển thị lỗi
    else Đủ cấu hình
        D->>G: Chỉ dẫn và câu hỏi hiện tại
        alt Người dùng dừng hoặc xóa
            U->>P: Hủy lượt hỏi
            P->>B: Dừng hoặc xóa
            B->>D: Yêu cầu hủy
            Note over B,D: Bỏ qua kết quả cũ nếu đến muộn
        else Trả lời đúng hạn
            G-->>D: Phản hồi
            D->>D: Kiểm tra trạng thái và nội dung
            D-->>B: Văn bản hợp lệ hoặc lỗi
            B-->>P: Cập nhật lượt hiện tại
        else Quá hạn
            D-->>B: Hủy và báo quá hạn
            B-->>P: Cho phép thử lại
        end
    end
```

*Hình 5. Gửi câu hỏi, hủy và loại phản hồi đến muộn*

Đây là luồng tương tác mong đợi theo các ca thử trợ lý. Trạng thái hội thoại phải được kiểm tra trước khi chèn câu trả lời, kể cả khi yêu cầu đã đến máy chủ trước thao tác hủy.

<a id="m107"></a>

```mermaid
sequenceDiagram
    participant N as NetworkInfo
    participant S as SyncService
    participant L as Dữ liệu cục bộ
    participant R as Nguồn từ xa
    N-->>S: Có kết nối
    S->>S: Kiểm tra đang chạy và kết nối
    loop Từng sự kiện SOS rồi từng chuyến chờ gửi
        S->>L: Lấy bản ghi chưa đồng bộ
        S->>R: Gửi bản ghi
        alt Gửi thành công
            R-->>S: Hoàn tất
            S->>L: Đánh dấu đã đồng bộ
        else Gửi lỗi
            S->>S: Ghi lỗi của nhóm
        end
    end
    S->>L: Đọc ID các điểm GPS chưa gửi
    Note over S,L: Chưa tải các điểm lên nguồn từ xa
    S->>L: Đánh dấu các ID đã đồng bộ
    Note over S,L: Hàm đồng bộ mốc trả về 0
    S->>L: Kiểm tra và nạp dữ liệu sơ cứu nếu thiếu
```

*Hình 6. Trình tự đồng bộ đang có trong SyncService*

Sơ đồ mô tả một lượt có kết nối. Mỗi nhóm chạy trong khối xử lý lỗi riêng. Nếu một nhóm gặp lỗi, dịch vụ ghi nhận lỗi rồi tiếp tục xử lý các nhóm sau. Hai ghi chú chỉ ra chỗ còn thiếu để đối chiếu dữ liệu với máy chủ.

<a id="m109"></a>

#### 2.2.5 Biểu đồ hoạt động

<a id="m110"></a>

```mermaid
flowchart TD
    A["Chuẩn bị chuyến đi"] --> B["Chọn vùng và tải bản đồ"]
    A --> C["Chọn tệp GPX"]
    B --> D["Kiểm tra dữ liệu có thể mở khi mất mạng"]
    C --> D
    D --> E{"GPS sẵn sàng?"}
    E -->|Chưa| F["Kiểm tra quyền và dịch vụ vị trí"]
    F --> E
    E -->|Có| G["Bắt đầu ghi hành trình"]
    G --> H{"Có tuyến hợp lệ?"}
    H -->|Có| I["Theo dõi khoảng cách đến tuyến"]
    H -->|Chưa| J["Ghi điểm không đánh giá lệch tuyến"]
    I --> K{"Kết thúc chuyến đi?"}
    J --> K
    K -->|Chưa| H
    K -->|Có| L["Dừng ghi và kiểm tra dữ liệu đã lưu"]
```

*Hình 7. Luồng sử dụng từ chuẩn bị đến kết thúc chuyến đi*

Hai nhánh chuẩn bị độc lập cho phép phân biệt tình huống thiếu ảnh bản đồ và thiếu đường tham chiếu. Khi chưa có GPX, chỉ có thể xem vị trí và ghi hành trình nếu thiết bị cung cấp được bản đo.

<a id="m112"></a>

```mermaid
flowchart TD
    A["Chọn vùng và mức zoom đã cấu hình"] --> B["Liệt kê các ô bản đồ"]
    B --> C{"Đã hủy?"}
    C -->|Có| D["Kết thúc mà không ghi dấu hoàn thành mới"]
    C -->|Không| E{"Tệp ảnh đã tồn tại?"}
    E -->|Có| F["Cập nhật bộ đếm"]
    E -->|Không| G["Yêu cầu ảnh theo z, x, y"]
    G -->|Lỗi hoặc ảnh rỗng| D
    G -->|Có dữ liệu| H["Ghi ảnh vào thư mục gói"]
    H --> F
    F --> I{"Còn ô chưa xử lý?"}
    I -->|Có| C
    I -->|Không| J{"Đã hủy ở bước cuối?"}
    J -->|Có| D
    J -->|Không| K["Ghi tệp .complete"]
```

*Hình 8. Vòng đời gói bản đồ ngoại tuyến*

Dấu hoàn thành thể hiện trạng thái của cả gói. Khi tải bị hủy, các tệp đã có thể được dùng lại. Cần kiểm tra thêm trường hợp tệp đã tồn tại nhưng nội dung bị hỏng.

<a id="m114"></a>

#### 2.2.6 Biểu đồ trạng thái

<a id="m115"></a>

```mermaid
stateDiagram-v2
    state "Không theo dõi" as Idle
    state "Chưa có cảnh báo" as Normal
    state "Đang cảnh báo lệch tuyến" as Alert
    [*] --> Idle
    Idle --> Normal : Bắt đầu ghi với tuyến hợp lệ
    Normal --> Alert : 3 lần liên tiếp trên 30 m
    Alert --> Normal : 3 lần liên tiếp dưới 20 m
    Normal --> Normal : Chưa đủ chuỗi xa
    Alert --> Alert : Chưa đủ chuỗi gần
    Normal --> Idle : Dừng ghi hoặc bỏ tuyến
    Alert --> Idle : Dừng ghi hoặc bỏ tuyến
```

*Hình 9. Máy trạng thái cảnh báo lệch tuyến*

Mỗi trạng thái có một bộ đếm cho hướng chuyển tiếp kế tiếp. Bản đo sai làm mất chuỗi liên tiếp nhưng giữ nguyên trạng thái cảnh báo. Dừng ghi hoặc bỏ tuyến đặt lại cả trạng thái và bộ đếm.

<a id="m117"></a>

#### 2.2.7 Thiết kế giao diện

GoRouter tổ chức năm đích chính trong thanh điều hướng. Màn hình khởi động, SOS và quản lý bản đồ ngoại tuyến có tuyến riêng. Việc tách trang quản lý gói khỏi bản đồ giúp phân biệt công việc chuẩn bị trước chuyến đi với thao tác theo dõi khi di chuyển.

<a id="m119"></a>

**Bảng 13. Chức năng của các thẻ điều hướng**

| Thẻ | Câu hỏi của người dùng | Nội dung ưu tiên |
| --- | --- | --- |
| Home | Tôi nên bắt đầu từ đâu? | Lối tắt tới tác vụ thường dùng. |
| Sơ Cứu | Tôi cần mở tài liệu nào? | Nhập mô tả, chọn dấu hiệu, danh mục. |
| Bản Đồ | Tôi đang ở đâu trên tuyến? | Vị trí, tuyến, trạng thái ghi. |
| Lộ Trình | Tôi cần xem thông tin đường đi nào? | Thông tin tuyến và hành trình. |
| AI | Tôi có thể hỏi thêm điều gì? | Tin nhắn và trạng thái dịch vụ mạng. |

**Đường đi tới một tài liệu**

Từ Sơ Cứu, người dùng có thể duyệt trực tiếp hoặc nhập mô tả. Hai đường đi hội tụ ở trang chi tiết. Khi quay lại, giao diện nên bảo toàn các lựa chọn vừa xác nhận để người dùng sửa một thông tin mà không phải nhập lại toàn bộ câu.

**Khả năng đọc ngoài trời**

Ứng dụng đang đặt ThemeMode.dark. Kết quả hiển thị ngoài trời còn phụ thuộc độ sáng, phản xạ và độ tương phản thực tế. Trong bài thử giao diện, nên yêu cầu người dùng xác định trạng thái ghi và tình trạng kết nối ở khoảng cách cầm máy thông thường. Nếu họ chỉ phân biệt bằng màu sắc, cần bổ sung nhãn chữ hoặc biểu tượng khác hình dạng.

<a id="m124"></a>

```mermaid
flowchart TD
    S["Khởi động"] --> R["GoRouter"]
    R --> X["SOS mô phỏng"]
    R --> T["Quản lý vùng ngoại tuyến"]
    R --> K["Khung điều hướng"]
    K --> A["Home"]
    K --> B["Sơ Cứu"]
    K --> C["Bản Đồ"]
    K --> D["Lộ Trình"]
    K --> E["AI"]
    B --> F["Danh mục"]
    B --> G["Mô tả hoặc chọn tay"]
    G --> H["Xác nhận dấu hiệu"]
    H --> I["Kết quả xếp hạng"]
    F --> J["Chi tiết hướng dẫn"]
    I --> J
```

*Hình 10. Cấu trúc màn hình và đường truy cập*

Năm thẻ thuộc cùng khung điều hướng. SOS và trình quản lý bản đồ là hai tuyến riêng. Các nút dưới thẻ Sơ Cứu biểu diễn thao tác bên trong tính năng, không nhất thiết là các đường dẫn GoRouter riêng.

Một thông báo hữu ích cần cho người dùng biết thao tác nào vừa thất bại, dữ liệu nào còn dùng được và cách tiếp tục. Bảng dưới đây đề xuất nội dung phản hồi cho các lỗi có thể tái hiện trong buổi thử. Câu chữ được viết theo góc nhìn của người cầm điện thoại.

<a id="m127"></a>

**Bảng 14. Phản hồi giao diện khi gặp lỗi**

| Tình huống | Thông báo đề xuất | Thao tác kế tiếp |
| --- | --- | --- |
| GPS không ổn định | Chưa đủ dữ liệu để xác định độ lệch. | Xem thời điểm cập nhật gần nhất. |
| Gói tải dở | Khu vực này chưa tải xong. | Thử lại khi có mạng. |
| Không có nhãn phù hợp | Chưa tìm được mục phù hợp với mô tả. | Chọn từ danh mục. |
| Trợ lý quá hạn | Chưa nhận được câu trả lời. | Thử lại hoặc mở Sơ Cứu. |

**Trường hợp đặc biệt của màn hình SOS**

SosPage triển khai thao tác giữ ba giây và có các biến tọa độ mẫu. Thao tác giữ giúp phân biệt một lần chạm ngắn với chủ ý kích hoạt. Tuy nhiên, hiệu ứng kết thúc bộ đếm chỉ xác nhận thao tác trên giao diện. Nó chưa chứng minh vị trí hiện tại đã được lấy hoặc thông tin đã tới người tiếp nhận.

**Đề xuất phân biệt trạng thái**

Trong buổi trình diễn, màn hình cần được giới thiệu là mô phỏng. Khi phát triển tiếp, nên tách các mốc đã tạo sự kiện, đã lưu tại máy, máy chủ đã nhận và người tiếp nhận đã phản hồi. Mỗi mốc phải có bằng chứng tương ứng, kèm thời gian và khả năng thử lại khi phù hợp.

<a id="m132"></a>

#### 2.2.8 Thiết kế cơ sở dữ liệu

AppDatabase sử dụng Drift với phiên bản lược đồ 2. Năm bảng phục vụ hai nhóm dữ liệu có vòng đời khác nhau. Kho hướng dẫn có thể được khởi tạo lại từ tài sản ứng dụng. Dữ liệu hành trình do người dùng tạo có giá trị riêng và cần được bảo toàn khi nâng cấp.

<a id="m134"></a>

**Bảng 15. Các bảng trong cơ sở dữ liệu cục bộ**

| Bảng | Đơn vị lưu trữ | Ý nghĩa trong ứng dụng |
| --- | --- | --- |
| FirstAidGuides | Một tài liệu | Nội dung tra cứu theo mã. |
| Trips | Một hành trình | Tên, thời điểm, quãng đường và độ cao tối đa. |
| TrackPoints | Một lần ghi vị trí | Tọa độ, độ chính xác và thời điểm đo. |
| Waypoints | Một mốc do người dùng chọn | Tên, ghi chú, loại mốc và đường dẫn ảnh. |
| SosEvents | Một sự kiện | Vị trí có thể trống, thời điểm vị trí và lời nhắn. |

**Quan hệ và tính toàn vẹn**

Một chuyến đi có thể có nhiều điểm ghi tự động và nhiều mốc đánh dấu. Hai nhóm liên kết theo tripId nhưng phục vụ hai mục đích khác nhau. Xóa một mốc ghi chú không nên làm thay đổi đường đã đi. Khi dựng lại hành trình phải sắp điểm theo thời gian đo để tránh đoạn nối bị đảo.

Trips và Waypoints có trường deletedAt. Khi triển khai đồng bộ xóa, cần bảo toàn dấu xóa đủ lâu để thiết bị khác không đưa bản ghi cũ trở lại. Ca kiểm thử nâng cấp nên tạo một chuyến đã kết thúc, một chuyến đang ghi và một mốc đã xóa, sau đó đối chiếu từng trạng thái sau khi mở cơ sở dữ liệu mới.

<a id="m138"></a>

```mermaid
erDiagram
    Trips ||--o{ TrackPoints : "ghi nhận"
    Trips ||--o{ Waypoints : "chứa"
    Trips {
        string id PK
        string name
        datetime startedAt
        datetime endedAt
        double totalDistanceKm
        boolean synced
    }
    TrackPoints {
        string id PK
        string tripId
        double latitude
        double longitude
        double accuracy
        datetime recordedAt
        boolean synced
    }
    Waypoints {
        string id PK
        string tripId
        string name
        string category
        datetime deletedAt
        boolean synced
    }
    SosEvents {
        string id PK
        double latitude
        double longitude
        datetime locationTime
        string message
        boolean synced
    }
    FirstAidGuides {
        string id PK
        string conditionNameVi
        string severity
        string stepsJson
        int version
    }
```

*Hình 11. Mô hình thực thể và quan hệ trong Drift*

Sơ đồ rút gọn các trường chính. tripId là liên kết logic tới Trips. Lược đồ không khai báo ràng buộc khóa ngoại cho hai cột này. SosEvents và FirstAidGuides tồn tại độc lập với vòng đời chuyến đi.

<a id="m140"></a>

```mermaid
erDiagram
    DISEASES ||--|| FIRST_AID : "có hướng dẫn"
    DISEASES ||--o{ MATRIX : "được mô tả bởi"
    SYMPTOMS ||--o{ MATRIX : "tham gia"
    DISEASES {
        string id PK
        string name
        boolean is_dangerous
        string required_contexts
    }
    FIRST_AID {
        string disease_id PK
        string steps
        string sources
        string reviewer
    }
    SYMPTOMS {
        string id PK
        string name
        boolean is_context
        string synonyms
    }
    MATRIX {
        string disease_id
        string symptom_id
        string frequency_level
    }
```

*Hình 12. Quan hệ giữa các tệp tri thức*

Mỗi dòng ma trận nối một tình huống với một nhãn. Một mã tình huống hiện có đúng một bản hướng dẫn tương ứng. Quan hệ này được kiểm tra trên dữ liệu đóng gói, độc lập với mô hình SQLite ở chương 3.

<a id="m142"></a>

### 2.3 Kết luận

Năm ca sử dụng cho thấy người dùng cần biết dữ liệu đến từ đâu và còn sử dụng được đến thời điểm nào. Trong thiết kế, trạng thái hoàn tất tải bản đồ, trạng thái lệch tuyến và trạng thái đồng bộ được quản lý riêng. Việc tách các trạng thái này cho phép kiểm tra từng chức năng mà không cần giả định toàn bộ dịch vụ đều sẵn sàng.

<a id="m144"></a>

## CHƯƠNG 3. XÂY DỰNG ỨNG DỤNG

<a id="m145"></a>

### 3.1 Lựa chọn công nghệ

<a id="m146"></a>

#### 3.1.1 Flutter và Dart

Nhóm sử dụng Flutter để xây dựng các màn hình cho Android và iOS bằng Dart. Các phần tính khoảng cách, kiểm tra điều kiện chuyển trạng thái và xếp hạng được tách khỏi widget. Nhờ đó, nhóm có thể kiểm tra một chuỗi tọa độ mà không cần mở bản đồ trên điện thoại. Những thành phần dùng thư viện gốc như định vị, đọc văn bản và suy luận ONNX vẫn cần được xác minh riêng trên mỗi nền tảng.

<a id="m148"></a>

#### 3.1.2 BLoC và GoRouter

BLoC tiếp nhận sự kiện từ màn hình rồi phát các trạng thái để cập nhật giao diện. Chẳng hạn, khi nhận yêu cầu phân tích mô tả, bộ xử lý chuyển qua trạng thái chờ, sau đó trả về danh sách dấu hiệu cần xác nhận. GoRouter quản lý các đích điều hướng. Cách phân chia này giúp việc chuyển trang không phụ thuộc vào chi tiết của thuật toán tìm kiếm.

<a id="m150"></a>

#### 3.1.3 Drift, SQLite và Supabase

SQLite lưu dữ liệu trên thiết bị. Drift cung cấp lớp truy vấn có kiểu dữ liệu và sinh mã từ lược đồ Dart. Khi một trường trong bảng thay đổi, mã được sinh cần được cập nhật đồng thời. Supabase được dùng cho các luồng trao đổi dữ liệu với máy chủ khi ứng dụng đã có cấu hình hợp lệ.

<a id="m152"></a>

#### 3.1.4 flutter_map và Geolocator

Thư viện flutter_map đảm nhiệm phần hiển thị bản đồ, còn Geolocator cung cấp vị trí và thông tin độ chính xác. Tệp GPX bổ sung hình học tuyến đường. Nhờ sử dụng ba nguồn riêng, bộ kiểm tra lệch tuyến có thể tính toán trên các cặp tọa độ ngay cả khi không có ảnh nền của khu vực.

<a id="m154"></a>

#### 3.1.5 ONNX Runtime và mô hình E5

Mô hình multilingual-e5-small được đóng gói dưới dạng ONNX INT8 để tạo vector ngữ nghĩa. Phần xử lý văn bản dùng thêm từ điển và chỉ mục TF-IDF. Với một câu đã khớp đầy đủ bằng các tầng cơ bản, ứng dụng có thể trả kết quả mà chưa cần nạp mô hình lớn.

<a id="m156"></a>

#### 3.1.6 Dio và dịch vụ Groq

Dio gửi yêu cầu tới dịch vụ trò chuyện và hỗ trợ hủy khi quá thời gian. Nhóm đặt trợ lý ở một thẻ riêng để người dùng phân biệt nội dung gửi qua mạng với dữ liệu tra cứu trong cẩm nang. Phần xử lý phản hồi kiểm tra trạng thái kết thúc trước khi đưa văn bản lên màn hình.

<a id="m158"></a>

### 3.2 Kiến trúc ứng dụng

<a id="m159"></a>

#### 3.2.1 Tổ chức mã nguồn theo Clean Architecture

TrekGuard AI chia mã ứng dụng theo miền chức năng trong lib/features. Các thư mục sơ cứu, trợ lý, xác thực, điều hướng và SOS có những thành phần riêng cho dữ liệu, nghiệp vụ và trình bày. Phần dùng chung như định tuyến, cơ sở dữ liệu và theo dõi mạng nằm trong lib/core. Cách tổ chức này giúp lần theo một thao tác từ màn hình tới nơi lưu dữ liệu.

<a id="m161"></a>

**Bảng 16. Trách nhiệm của các lớp trong ứng dụng**

| Lớp | Trách nhiệm | Ví dụ khi thay đổi |
| --- | --- | --- |
| Trình bày | Nhận thao tác, hiển thị trạng thái. | Đổi cách sắp xếp thẻ tài liệu. |
| Nghiệp vụ | Diễn đạt yêu cầu và hợp đồng dữ liệu. | Thay quy tắc chọn mục phù hợp. |
| Dữ liệu | Đọc tệp, truy vấn hoặc gọi dịch vụ. | Thay cách nạp nội dung từ bộ nhớ. |

**Mức độ áp dụng kiến trúc**

Trong nhánh phân tích văn bản, bộ xử lý sự kiện còn gọi trực tiếp dịch vụ AI để trích xuất và xếp hạng. Trang bản đồ cũng quản lý luồng vị trí và trạng thái hiển thị. Vì vậy, cần xem xét từng đường gọi cụ thể khi đánh giá mức độ tách lớp.

Một bước cải tiến có thể kiểm chứng là đưa điều kiện lựa chọn giữa tra cứu cơ bản và ngữ nghĩa vào một hợp đồng riêng. Khi đó có thể mô phỏng mô hình lỗi mà không cần dựng trang Flutter hoặc nạp tệp lớn.

<a id="m165"></a>

```mermaid
flowchart TB
    subgraph UI["Trình bày"]
        Page["FirstAidPage"] --> Bloc["FirstAidBlocHandler"]
    end
    subgraph Domain["Nghiệp vụ"]
        Use["GetAllFirstAidGuidesUseCase"] --> Repo["FirstAidRepository"]
    end
    subgraph Data["Dữ liệu"]
        Impl["FirstAidRepositoryImpl"] --> Local["FirstAidLocalDatasource"]
        AI["FirstAidAiService"] --> Worker["FirstAidIsolateWorker"]
    end
    Bloc -->|Mở danh mục| Use
    Impl -. Triển khai .-> Repo
    Bloc -->|Trích xuất và xếp hạng| AI
```

*Hình 13. Phụ thuộc giữa các lớp trong mô-đun sơ cứu*

Mũi tên liền thể hiện lớp sử dụng một thành phần. Kho triển khai tuân theo hợp đồng của tầng nghiệp vụ. Đường gọi trực tiếp từ BLoC sang dịch vụ AI cho thấy một điểm còn phụ thuộc vào tầng dữ liệu.

<a id="m167"></a>

#### 3.2.2 Khởi động và quản lý trạng thái

<a id="m168"></a>

```mermaid
flowchart TD
    A["Khởi tạo Flutter"] --> B{"Đã cấu hình Supabase?"}
    B -->|Có| C{"Khởi tạo thành công?"}
    B -->|Chưa| D["Không bật đồng bộ"]
    C -->|Không| D
    C -->|Có| E["Cho phép đồng bộ"]
    D --> F{"Khởi tạo DI thành công?"}
    E --> F
    F -->|Không| G["Ghi nhật ký lỗi"]
    F -->|Có| H{"Đã cho phép đồng bộ?"}
    H -->|Có| I["Lắng nghe thay đổi mạng"]
    H -->|Không| J["Chạy TrekGuardApp"]
    I --> J
    G --> J
```

*Hình 14. Khởi động khi dịch vụ trực tuyến chưa sẵn sàng*

Biến syncAvailable chỉ chuyển sang đúng sau khi Supabase khởi tạo thành công. Giao diện có thể được dựng sau khi xử lý ngoại lệ, vì vậy phép thử khởi động phải mở tiếp một tính năng cần phụ thuộc đã đăng ký.

Ứng dụng khởi tạo liên kết Flutter trước khi đọc cấu hình. Biến syncAvailable ghi nhận việc khởi tạo Supabase có thành công hay không. Khi cấu hình còn là giá trị mẫu hoặc khởi tạo phát sinh ngoại lệ, chương trình vẫn đi tới bước tạo giao diện. Bộ lắng nghe đồng bộ chỉ được khởi động khi dịch vụ đã sẵn sàng và việc lấy phụ thuộc thành công.

**Trình tự của một lượt tra cứu**

<a id="m172"></a>

**Bảng 17. Các bước xử lý một lượt tra cứu**

| Bước | Thành phần xử lý | Dữ liệu chuyển tiếp |
| --- | --- | --- |
| 1 | Trang Sơ Cứu | Văn bản hoặc yêu cầu mở danh mục. |
| 2 | Bộ xử lý BLoC | Kết quả trích xuất và danh sách nhãn cho phép chọn. |
| 3 | Người dùng | Tập lựa chọn đã hiệu chỉnh. |
| 4 | Dịch vụ xếp hạng | Các mã mục phù hợp và nội dung tương ứng. |
| 5 | Trang chi tiết | Tài liệu được chọn, điều khiển đọc và dừng. |

**Một lỗi khởi tạo có thể bị che khuất**

Khối bắt lỗi trong main cho phép hiển thị ứng dụng khi có sự cố. Tuy nhiên, việc trang đầu xuất hiện chưa chứng minh mọi phụ thuộc đã được đăng ký. Một phép thử khởi động có giá trị cần mở tiếp danh mục và bản đồ, sau đó kiểm tra kết quả của thao tác đầu tiên ở từng trang.

Tương tự, đọc văn bản qua TTS còn phụ thuộc công cụ giọng nói trên máy. Để kiểm tra khả năng sử dụng ngoại tuyến, cần thử cả máy có sẵn giọng tiếng Việt và máy chưa cài giọng. Trong cả hai trường hợp, nội dung chữ cần luôn truy cập được.

<a id="m176"></a>

#### 3.2.3 Cấu hình và dịch vụ phụ thuộc

Một bản cài có thể khởi động được nhưng chỉ một số dịch vụ sẵn sàng. Ví dụ, ứng dụng đã đóng gói tài liệu và mô hình nhưng máy chủ bản đồ thử nghiệm nằm ngoài mạng của thiết bị. Nếu chỉ dùng một biểu tượng trực tuyến chung, người dùng khó biết vì sao đọc tài liệu thành công trong khi tải vùng thất bại.

<a id="m178"></a>

**Bảng 18. Điều kiện sử dụng các dịch vụ**

| Phụ thuộc | Khi nào cần | Phương án kiểm tra |
| --- | --- | --- |
| Tệp JSON và chỉ mục | Mở tài liệu, nhận dạng dấu hiệu. | Đối chiếu mã và thử khởi động không mạng. |
| ONNX Runtime | Khi cần suy luận ngữ nghĩa. | Đo lần khởi tạo và mô phỏng lỗi nạp. |
| Máy chủ ảnh bản đồ | Chuẩn bị vùng mới. | Tải một vùng rồi mở lại khi ngắt mạng. |
| Supabase | Đồng bộ dữ liệu. | Đối chiếu bản ghi phía nhận. |
| Groq | Gửi câu hỏi trực tuyến. | Thử thiếu cấu hình, quá hạn và hủy. |

**Quản lý môi trường**

Địa chỉ tải ảnh mặc định dùng 10.0.2.2 và cổng 8080 trong cấu hình phát triển. Trước khi thử trên điện thoại, nhóm cần kiểm tra máy có truy cập được máy chủ đã chọn và lấy đúng ảnh theo bộ tọa độ z, x, y. Việc chỉ mở giao diện quản lý vùng sẽ bỏ qua lỗi cấu hình này.

Với trợ lý, bản trình diễn có thể dùng dịch vụ giả để kiểm tra giao diện. Khi phát hành rộng, nên đưa thông tin xác thực dịch vụ về phía máy chủ trung gian và giới hạn yêu cầu theo phiên. Báo cáo chỉ mô tả vai trò cấu hình, không công bố giá trị khóa.

<a id="m182"></a>

### 3.3 Xây dựng chức năng tra cứu sơ cứu bằng trí tuệ nhân tạo

<a id="m183"></a>

#### 3.3.1 Xây dựng kho tri thức

Dữ liệu sơ cứu được tổ chức thành danh mục tình huống, danh mục dấu hiệu, ma trận liên kết và tài liệu. Cách tách này cho phép bổ sung một cách diễn đạt mới mà vẫn giữ nguyên phần văn bản hướng dẫn. Mã định danh là phần kết nối giữa xử lý ngôn ngữ và nội dung hiển thị.

<a id="m185"></a>

**Bảng 19. Cấu trúc và quy mô kho tri thức**

| Tệp | Số lượng kiểm đếm | Vai trò |
| --- | --- | --- |
| diseases.json | 36 mục | 16 mục có cờ nguy hiểm, 18 mục có điều kiện bối cảnh. |
| symptoms.json | 78 nhãn | 10 bối cảnh và 68 dấu hiệu còn lại. |
| matrix.csv | 215 cặp | Gắn từng mục với dấu hiệu và mức tần suất. |
| first_aid.json | 36 hướng dẫn | Nội dung, lưu ý, nguồn và trạng thái duyệt. |

**Kiểm tra trước khi đóng gói**

Khi đối chiếu hai tập mã, cả 36 mục đều có hướng dẫn tương ứng. Ma trận có 215 cặp khác nhau và không có mã tham chiếu ngoài hai danh mục. Tất cả 78 nhãn đều xuất hiện ít nhất một lần. Kiểm tra này phát hiện được lỗi gõ sai mã ngay cả khi tệp vẫn đọc được bình thường.

**Tính thưa của ma trận**

Có 36 × 78 = 2.808 cặp khả dĩ. Số liên kết thực tế chiếm khoảng 7,66%. Vì phần lớn cặp không có trọng số riêng, cách thuật toán xử lý giá trị thiếu ảnh hưởng trực tiếp tới điểm số. Bộ xếp hạng dùng giá trị nền cho ô trống để phần đóng góp của liên kết chưa biết bằng không.

*Số liệu kiểm đếm trực tiếp từ lib/models/data. Tính toàn vẹn mã không xác minh nội dung y tế.*

<a id="m191"></a>

#### 3.3.2 Trích xuất dấu hiệu trong câu tiếng Việt

<a id="m192"></a>

```mermaid
flowchart TD
    A["Câu tiếng Việt"] --> B["Chuẩn hóa và tách mệnh đề"]
    B --> C["Từ điển và TF-IDF"]
    C --> D{"Đã khớp mọi mệnh đề?"}
    D -->|Có| E["Giữ kết quả cơ bản"]
    D -->|Chưa| F{"Có thể dùng tầng ngữ nghĩa?"}
    F -->|Không| E
    F -->|Có| G["Phân tích lại với E5 INT8"]
    G -->|Lỗi| E
    G -->|Thành công| H["Nhãn và trạng thái phủ định"]
    E --> H
    H --> I["Người dùng xác nhận hoặc sửa nhãn"]
    I --> J["Xếp hạng tài liệu"]
```

*Hình 15. Lựa chọn tầng trích xuất và xử lý khi mô hình lỗi*

Dịch vụ kiểm tra độ phủ các mệnh đề trước khi mở mô hình. Nếu cần tầng ngữ nghĩa, worker nhận lại câu gốc. Khi không khởi tạo được worker này, kết quả cơ bản vẫn được giữ để người dùng xem lại.

Một câu mô tả có thể chứa đồng thời bối cảnh, dấu hiệu xuất hiện và dấu hiệu bị phủ định. Ví dụ giả định “vừa trượt chân, mắt cá sưng nhưng không buồn nôn” có ít nhất ba mẩu thông tin. Nếu hệ thống chỉ đếm từ khóa, phần cuối có thể bị hiểu ngược. Vì vậy phạm vi của từ phủ định cần được kiểm tra ngay khi tách câu.

**Ba tầng xử lý**

<a id="m196"></a>

**Bảng 20. Ba tầng nhận dạng dấu hiệu**

| Tầng | Tín hiệu sử dụng | Trường hợp cần chú ý |
| --- | --- | --- |
| Từ điển | Tên chuẩn và các cách gọi đã biết. | Cụm từ dài có thể chứa một từ khóa ngắn hơn. |
| TF-IDF | Mức tương đồng của đặc trưng văn bản. | Câu gần giống về chữ nhưng khác nghĩa. |
| Embedding | Vector ngữ nghĩa từ mô hình E5. | Câu gần nghĩa có thể khác ở từ phủ định. |

Cấu hình lưu trong manifest ghi ngưỡng TF-IDF là 0,58 và ngưỡng embedding là 0,90. Hai điểm số được sinh bởi hai phương pháp khác nhau nên không thể suy ra tầng sau chính xác hơn chỉ vì có ngưỡng lớn hơn.

**Xác nhận trước khi tra cứu**

Người dùng cần phân biệt ba trạng thái gồm có dấu hiệu, xác nhận không có và chưa biết. Một dấu hiệu không được nhắc tới sẽ không tự động trở thành bằng chứng phủ định. Khi kiểm thử, có thể giữ nguyên phần đầu câu và thay riêng cụm cuối bằng khẳng định, phủ định rồi bỏ hẳn để kiểm tra ba đường xử lý.

<a id="m200"></a>

#### 3.3.3 Xếp hạng tài liệu

DiseaseRanker tính điểm cho từng ứng viên dựa trên các nhãn đã xác nhận. Gọi p là trọng số liên kết của một nhãn với ứng viên và ε là mức nền 0,02. Nhãn xuất hiện đóng góp ln(p/ε). Nhãn bị phủ định đóng góp ln((1−p)/(1−ε)). Các nhãn chưa biết không tham gia tổng.

<a id="m202"></a>

**Bảng 21. Trọng số và mức đóng góp của từng nhóm liên kết**

| Mức trong ma trận | Trọng số p | Số cặp | Điểm khi có |
| --- | --- | --- | --- |
| Rất thường gặp | 0,85 | 92 | 3,75 |
| Thường gặp | 0,60 | 74 | 3,40 |
| Thỉnh thoảng | 0,30 | 42 | 2,71 |
| Hiếm | 0,10 | 7 | 1,61 |

**Ví dụ tính điểm**

Một liên kết 0,85 được xác nhận cho khoảng 3,75 điểm. Nếu người dùng đồng thời phủ định một liên kết 0,60, tổng giảm khoảng 0,90 điểm, còn 2,85 trước các điều chỉnh. Với ô trống, p bằng ε nên cả hai công thức cho ln(1) = 0. Mức điểm biểu diễn thứ tự tương đối giữa các tài liệu.

**Điều kiện giữ ứng viên**

Ở chế độ lọc mặc định, ứng viên cần ít nhất một khớp mức rất thường gặp, đáp ứng bối cảnh bắt buộc nếu có và đạt ngưỡng 1,50. Cờ nguy hiểm cộng 0,50 khi khớp ít nhất hai nhãn dương. Thiếu bối cảnh bị trừ 5 điểm và còn bị loại ở bước lọc mặc định. Danh sách trả về tối đa năm mục.

Điều này giải thích vì sao một nhãn hiếm dù đóng góp 1,61 điểm vẫn chưa đủ để tự đưa một mục vào danh sách.

*Công thức và điều kiện • lib/models/src/disease_ranker.dart.*

<a id="m209"></a>

```mermaid
flowchart TD
    A["Tách nhãn có và nhãn bị phủ định"] --> B{"Có nhãn dương?"}
    B -->|Không| N["Chưa đủ thông tin"]
    B -->|Có| C["Xét từng ứng viên"]
    C --> D["Tính tổng log và điều chỉnh điểm"]
    D --> E{"Đủ bối cảnh và có khớp cốt lõi?"}
    E -->|Có| F{"Điểm LLR từ 1,50 trở lên?"}
    E -->|Không| G["Loại ứng viên"]
    F -->|Không| G
    F -->|Có| H["Giữ ứng viên"]
    G --> I{"Còn ứng viên chưa xét?"}
    H --> I
    I -->|Có| C
    I -->|Không| J{"Danh sách giữ lại rỗng?"}
    J -->|Có| N
    J -->|Không| K["Sắp xếp và lấy tối đa 5 mục"]
```

*Hình 16. Điều kiện xếp hạng ở chế độ lọc mặc định*

Việc cộng điểm cho nhóm nguy hiểm không cho phép bỏ qua điều kiện bối cảnh hoặc khớp cốt lõi. Khi không còn ứng viên nào, người dùng cần có đường quay lại phần xác nhận.

<a id="m211"></a>

#### 3.3.4 Tổ chức suy luận trên thiết bị

Mô hình E5 lượng tử hóa INT8 là thành phần lớn nhất trong các tệp phục vụ suy luận. Nếu luôn mở mô hình trước khi hiển thị danh mục, cả người chỉ muốn đọc một tài liệu cũng phải chịu chi phí khởi tạo. FirstAidAiService tách bộ xử lý cơ bản và bộ xử lý ngữ nghĩa để trì hoãn bước này.

<a id="m213"></a>

**Bảng 22. Kích thước các thành phần phục vụ suy luận**

| Thành phần | Kích thước tệp | Mục đích |
| --- | --- | --- |
| e5_small_int8.onnx | 112,68 MiB | Sinh biểu diễn ngữ nghĩa. |
| sp_vocab.json | 9,14 MiB | Từ vựng dùng khi tách token. |
| tfidf_index.bin | 0,49 MiB | Chỉ mục tìm kiếm theo văn bản. |
| Vector nhãn INT8 | 0,41 MiB | Đối chiếu với biểu diễn câu nhập. |

**Chi phí lần đầu và lần sau**

Dịch vụ chạy lượt trích xuất cơ bản trước. Khi còn phần cần xử lý ngữ nghĩa, dịch vụ có thể khởi tạo worker bổ sung và tái sử dụng nó. Nếu nhánh này lỗi, kết quả cơ bản vẫn được giữ lại. Một phép đo chỉ dùng các câu quen thuộc có thể bỏ qua hoàn toàn chi phí nạp mô hình.

**Lý do tách isolate**

Worker cho phép thực hiện xử lý nặng ngoài luồng dựng giao diện. Việc chuyển dữ liệu, tạo phiên suy luận và duy trì tài nguyên vẫn phát sinh chi phí. Do đó cần theo dõi cả thời gian đến khi giao diện cập nhật lẫn RAM đỉnh lúc mở mô hình. Tổng kích thước tệp trên đĩa không đủ để suy ra hai đại lượng này.

*Đơn vị MiB bằng 1.048.576 byte. Dung lượng được tính từ các tệp trong lib/models/build_assets.*

<a id="m219"></a>

#### 3.3.5 Tích hợp trợ lý trực tuyến

Người dùng có thể hỏi về việc chuẩn bị chuyến đi qua thẻ AI. Lớp dữ liệu gửi yêu cầu tới Groq bằng Dio. Phần messages gồm chỉ dẫn hệ thống và câu hỏi hiện tại. Việc chỉ chuyển một lượt giúp giới hạn nội dung gửi đi nhưng câu hỏi tiếp nối như “thế còn ngày mai?” có thể thiếu bối cảnh.

**Hợp đồng phản hồi**

<a id="m222"></a>

**Bảng 23. Điều kiện xử lý phản hồi của trợ lý**

| Điều kiện | Hành vi trong lớp dữ liệu |
| --- | --- |
| Phản hồi hoàn tất | Lấy nội dung khi lý do kết thúc là stop và văn bản hợp lệ. |
| Chứa phần suy luận nội bộ | Loại khối think và kiểm tra phần văn bản còn lại. |
| Hết thời gian | Hủy yêu cầu qua CancelToken và phát sinh lỗi quá hạn. |
| Thiếu nội dung hợp lệ | Trả lỗi định dạng để tầng trên xử lý. |

**Ranh giới với tính năng sơ cứu**

Chỉ dẫn hệ thống yêu cầu trả lời ngắn bằng tiếng Việt, tránh giả định có vị trí hoặc thời tiết trực tiếp và hướng câu hỏi y tế về chức năng tra cứu. Đây là quy tắc gửi cho mô hình. Việc tuân thủ cần được đo bằng tập câu hỏi kiểm thử, đặc biệt với yêu cầu thay đổi vai trò hoặc yêu cầu xác nhận một hành động ngoài khả năng của ứng dụng.

**Kịch bản tranh chấp phản hồi**

Người dùng gửi câu hỏi rồi xóa cuộc trò chuyện trước khi máy chủ trả lời. Nếu phản hồi cũ được chèn lại, thao tác xóa đã mất tác dụng. Ca kiểm thử cần cho phản hồi đến sau thao tác xóa và kiểm tra cả danh sách tin nhắn lẫn trạng thái chờ.

<a id="m227"></a>

### 3.4 Xây dựng bản đồ và lưu trữ dữ liệu hành trình

<a id="m228"></a>

#### 3.4.1 Tải và quản lý bản đồ ngoại tuyến

OfflineTileStore chia bản đồ thành các gói hình chữ nhật. Ở mỗi mức thu phóng z, kinh độ được đổi sang chỉ số cột x và vĩ độ được chiếu theo Mercator để lấy hàng y. Vì tính cả hai mép, số ảnh bằng số cột nhân số hàng sau khi cộng một vào từng hiệu chỉ số.

<a id="m230"></a>

**Bảng 24. Số ảnh trong từng gói theo mức thu phóng**

| Gói cấu hình | z10–12 | z13 | z14 | z15 | Tổng |
| --- | --- | --- | --- | --- | --- |
| Đà Nẵng và Sơn Trà | 38 | 64 | 225 | 900 | 1.227 |
| Bà Nà – Núi Chúa | 22 | 30 | 90 | 342 | 484 |
| Đèo Hải Vân | 18 | 30 | 99 | 357 | 504 |

**Ảnh hưởng của độ chi tiết**

Riêng mức 15 của gói Đà Nẵng và Sơn Trà chiếm khoảng 73,35% số ảnh. Nếu chỉ tính đến mức 14, gói này còn 327 ảnh. Chênh lệch cho thấy giá trị của một lựa chọn mức chi tiết khi chuẩn bị chuyến đi. Dung lượng thực tế còn phụ thuộc từng ảnh nên tỷ lệ trên chỉ phản ánh số tệp.

**Gián đoạn và tiếp tục**

Vòng tải bỏ qua tệp đã tồn tại, cập nhật tiến độ sau mỗi mười ảnh hoặc ở ảnh cuối. Dấu .complete chỉ được ghi sau khi hoàn tất và kiểm tra hủy. Nếu ứng dụng dừng giữa lúc ghi một ảnh, sự tồn tại của tệp chưa bảo đảm tệp đọc được. Một cải tiến là ghi vào tệp tạm, kiểm tra giải mã rồi mới đổi tên.

*Số ảnh được tính lại từ các giới hạn địa lý trong offline_tile_store.dart. Chưa tải các gói để đo byte.*

<a id="m236"></a>

#### 3.4.2 Xử lý tuyến GPX và cảnh báo lệch tuyến

GpxRoute ưu tiên đọc đường ghi, sau đó đến tuyến và các điểm mốc. Chiều dài được tính bằng tổng khoảng cách giữa từng cặp điểm liên tiếp. Để đo độ lệch, OffRouteMonitor tìm đoạn gần vị trí nhất. Cách này tránh trường hợp người dùng đứng giữa hai đỉnh cách xa nhau bị coi là rời tuyến dù đang nằm trên đoạn nối.

**Mô phỏng chuỗi bản đo hợp lệ**

<a id="m239"></a>

**Bảng 25. Ví dụ theo dõi chuỗi vị trí so với tuyến**

| Lần đo | Độ lệch | Trạng thái sau cập nhật |
| --- | --- | --- |
| 1–2 | 31 m, 34 m | Hai lần xa, chưa phát cảnh báo. |
| 3 | 30 m | Đúng ngưỡng nên chuỗi xa bị ngắt. |
| 4–6 | 35 m, 38 m, 36 m | Lần 6 chuyển sang lệch tuyến. |
| 7 | 24 m | Vẫn đang lệch, chưa đủ gần để phục hồi. |
| 8–10 | 19 m, 17 m, 18 m | Lần 10 xác nhận quay lại tuyến. |

**Vì sao cần hai ngưỡng**

Khi sai số ngang vượt 25 m, bản đo không đủ điều kiện quyết định và chuỗi liên tiếp bị ngắt. Khi đang đi đúng tuyến, ba lần liên tiếp trên 30 m mới kích hoạt. Khi đã lệch, ba lần dưới 20 m mới phục hồi. Vùng giữa hai ngưỡng giúp tránh đảo trạng thái liên tục.

Đổi lại, thời gian cảnh báo phụ thuộc tần suất nhận điểm đạt chuẩn. Ba bản đo có thể đến rất chậm nếu tín hiệu gián đoạn. Vì thế cần hiển thị độ mới của vị trí tách biệt với trạng thái lệch tuyến.

*Ví dụ mô phỏng theo gpx_route.dart và off_route_monitor.dart. Các khoảng cách không phải số đo thực địa.*

<a id="m244"></a>

#### 3.4.3 Đồng bộ dữ liệu khi kết nối trở lại

Một bản ghi có thể tồn tại ở máy trong thời gian dài trước khi có đường truyền. Để kiểm tra thiết kế, nhóm lấy một sự kiện SOS làm ví dụ ở tầng kho dữ liệu. Kho tạo bản ghi cục bộ trước, kiểm tra kết nối rồi thử tải lên. Khi việc tải lên thành công, kho mới gọi hàm đánh dấu đã đồng bộ.

<a id="m246"></a>

**Bảng 26. Hiện trạng xử lý các nhóm bản ghi trong SyncService**

| Luồng trong SyncService | Thao tác quan sát được | Đánh giá |
| --- | --- | --- |
| Sự kiện SOS | Tải từng sự kiện rồi đánh dấu. | Có thứ tự gửi và ghi nhận ở phía ứng dụng. |
| Chuyến đi | Tải từng chuyến rồi cập nhật cờ. | Cần kiểm tra phản hồi khi gửi lại. |
| Điểm hành trình | Lấy danh sách ID rồi đánh dấu trực tiếp. | Thiếu bước tải dữ liệu trong hàm này. |
| Mốc đánh dấu | Hàm trả về 0. | Chưa có xử lý trong luồng này. |

**Tình huống mất xác nhận**

Giả sử máy chủ đã lưu một chuyến nhưng kết nối bị ngắt trước khi điện thoại nhận phản hồi. Nếu gửi lại bằng mã mới, một chuyến có thể xuất hiện hai lần. Phương án đề xuất là dùng mã nhất quán qua mọi lần thử và để phía nhận xử lý lặp theo mã đó.

Đối với điểm GPS, cần nhóm theo chuyến, gửi theo lô và chỉ cập nhật các ID đã được xác nhận. Khi máy chủ chỉ nhận một phần, phần còn lại vẫn phải xuất hiện trong lần quét kế tiếp. Một phép đối chiếu số lượng giữa hai phía sẽ phát hiện được lỗi mà việc chỉ nhìn cờ synced dễ bỏ qua.

*Phạm vi nhận xét • _syncTrackPoints và _syncWaypoints trong lib/core/network/sync_service.dart.*

<a id="m251"></a>

### 3.5 Kết quả ứng dụng và đánh giá

<a id="m252"></a>

#### 3.5.1 Phương pháp đánh giá

Báo cáo sử dụng bốn loại bằng chứng. Kiểm kê tệp trả lời câu hỏi dữ liệu có nhất quán hay không. Chạy bộ xếp hạng Python kiểm tra thứ tự ứng viên khi đã biết nhãn. Lệnh Flutter kiểm tra phần mã được môi trường hiện tại biên dịch. Các chỉ số lưu sẵn mô tả kết quả của lần hiệu chỉnh trước.

<a id="m254"></a>

**Bảng 27. Phạm vi của từng nguồn bằng chứng**

| Bằng chứng | Đầu vào | Giới hạn suy luận |
| --- | --- | --- |
| Kiểm kê trực tiếp | JSON, CSV, tệp nhị phân. | Xác nhận cấu trúc và số lượng. |
| Thực nghiệm Python | 180 bộ nhãn trong test_rank. | Đánh giá khâu xếp hạng độc lập. |
| Flutter test | Các ca trong thư mục test. | Phụ thuộc môi trường và mã được sinh. |
| Manifest | Chỉ số dev và test đã lưu. | Chưa tái chạy toàn bộ quy trình hiệu chỉnh. |

**Tổ chức môi trường**

Mốc mã nguồn là 7863666 trên nhánh lequoctri sau khi đồng bộ develop. Phép đo Python chạy trên Windows 11, Python 3.14.15. Bộ xếp hạng được khởi tạo từ danh mục và ma trận của dự án. Không có yêu cầu tới Groq trong phép đo này.

**Nguyên tắc diễn giải**

Khi một tệp kiểm thử không biên dịch, các hành vi được mô tả trong tệp vẫn là mục tiêu cần kiểm tra. Không thể kết luận tất cả các hành vi ấy đều sai hoặc đã đạt. Tương tự, kiểm tra cấu trúc hướng dẫn chỉ xác nhận phần mềm tìm được tài liệu theo mã. Chất lượng nội dung cần quy trình đánh giá khác.

<a id="m259"></a>

#### 3.5.2 Độ phủ dữ liệu

Tập phát triển gồm 150 câu với 317 lượt nhãn. Tập kiểm thử có 242 câu với 539 lượt nhãn. Sau khi chuyển chữ thường và chuẩn hóa khoảng trắng, số câu phân biệt trong từng tập vẫn lần lượt là 150 và 242. Không phát hiện câu trùng nguyên văn giữa hai tập theo phép so sánh này.

<a id="m261"></a>

**Bảng 28. Thống kê hai tập dữ liệu văn bản**

| Chỉ số | Phát triển | Kiểm thử |
| --- | --- | --- |
| Số câu | 150 | 242 |
| Lượt nhãn trung bình mỗi câu | 2,11 | 2,23 |
| Câu có ít nhất một phủ định | 40 | 78 |
| Tỷ lệ câu có phủ định | 26,67% | 32,23% |
| Câu không gắn nhãn | 0 | 0 |

**Khoảng trống của tập đánh giá**

Không có câu nào mang danh sách nhãn rỗng. Vì thế, nếu chỉ dựa trên hai tệp này, khó đánh giá khả năng từ chối câu ngoài miền, chẳng hạn “mai đoàn mình xuất phát lúc mấy giờ?”. Một bộ trích xuất luôn cố gắng gắn một nhãn có thể tạo ra gợi ý không liên quan trong tình huống đó.

**Đề xuất mở rộng**

Bộ bổ sung nên chứa câu hỏi về hành trình, câu gõ thiếu dấu, tên địa danh và các câu mô tả người khác. Với mỗi cách diễn đạt, cần giữ nguyên nhóm câu cùng nguồn trong một tập để hạn chế các biến thể gần giống xuất hiện ở cả hai phía. Phép kiểm tra trùng nguyên văn hiện tại chưa phát hiện được diễn đạt lại hoặc hoán đổi từ.

*Dữ liệu • dev_text.jsonl và test_text.jsonl. Mỗi dòng được giải mã thành một bản ghi JSON.*

<a id="m267"></a>

#### 3.5.3 Kết quả trích xuất và xếp hạng

Chỉ số trích xuất trong bảng được đọc từ tuned_config trong assets_manifest.json. Precision mô tả tỷ lệ nhãn dự đoán đúng trong các nhãn được đưa ra. Recall mô tả tỷ lệ nhãn chuẩn đã tìm lại được. F1 là trung bình điều hòa của hai đại lượng.

<a id="m269"></a>

**Bảng 29. Chỉ số trích xuất được lưu trong manifest**

| Chỉ số đã lưu | Phát triển | Kiểm thử |
| --- | --- | --- |
| Precision | 87,70% | 91,03% |
| Recall | 85,49% | 88,50% |
| F1 | 86,58% | 89,75% |
| Tỷ lệ dương tính giả do phủ định | 8,51% | 2,06% |

**Phép chạy độc lập trên bộ nhãn**

Báo cáo nạp DiseaseRanker của Python và lần lượt truyền present_ids cùng negated_ids trong test_rank.jsonl. Sau khi sắp xếp các mã trong từng tập để kiểm tra trùng, có 180 tổ hợp đầu vào khác nhau, bao phủ 36 mục tiêu. Cả 180 lần, mã đứng đầu trùng target_disease_id. Tỷ lệ trúng ở hạng 1 và trong năm hạng đầu đều bằng 100% trên bộ này.

**Vì sao hai kết quả khác nhau**

Thực nghiệm thứ hai bắt đầu sau bước hiểu câu. Nếu một nhãn quan trọng bị bỏ sót khi người dùng nhập văn bản, bộ xếp hạng sẽ nhận đầu vào khác với bộ nhãn chuẩn. Không thể áp trực tiếp tỷ lệ 180/180 cho câu nhập tự do hoặc dùng tỷ lệ này để suy ra hiệu quả y tế.

Bước đánh giá tiếp theo là ghép mỗi câu với một mục tiêu đã được duyệt rồi đo kết quả trước và sau khi người dùng sửa nhãn. Chênh lệch sẽ cho thấy giá trị của bước xác nhận.

*Hai nguồn kết quả độc lập • assets_manifest.json và pipeline/extractor_and_ranker.py.*

<a id="m276"></a>

```mermaid
flowchart LR
    A["242 câu kiểm thử"] --> B["Trích xuất nhãn"]
    B --> C["So với nhãn chuẩn"]
    C --> D["F1 đã lưu 89,75%"]
    E["180 bộ nhãn chuẩn"] --> F["Xếp hạng Python"]
    F --> G["So với mã đích"]
    G --> H["Đúng hạng 1 ở 180/180 mẫu"]
```

*Hình 17. Hai phép đánh giá với đầu vào khác nhau*

Nhánh trên đánh giá nhãn trích xuất từ văn bản. Nhánh dưới bắt đầu bằng nhãn đã biết. Để đánh giá toàn luồng cần thêm dữ liệu ghép câu gốc với tài liệu đích đã được duyệt.

<a id="m278"></a>

#### 3.5.4 Đo thời gian xử lý

Để đo riêng chi phí xếp hạng, nhóm nạp dữ liệu một lần và chạy trước một lượt trên 180 mẫu. Tiếp theo, đồng hồ time.perf_counter ghi thời gian cho 50 lượt, mỗi lượt xử lý đủ 180 mẫu theo thứ tự tệp và thu danh sách mã kết quả. Tổng số lần gọi trong phần đo là 9.000.

<a id="m280"></a>

**Bảng 30. Thời gian xử lý một lượt 180 bộ nhãn**

| Thống kê cho một lượt 180 mẫu | Thời gian |
| --- | --- |
| Nhỏ nhất | 20,37 ms |
| Trung vị | 25,19 ms |
| Phân vị 95 theo thứ hạng gần trên | 32,44 ms |
| Lớn nhất | 33,06 ms |

**Đọc kết quả**

Chia trung vị một lượt cho 180 được khoảng 0,140 ms mỗi mẫu. Đây là chi phí bình quân trong lượt có thời gian trung vị. Muốn biết phân vị 95 của một yêu cầu riêng lẻ cần ghi thời gian từng yêu cầu. Phân vị 95 trong bảng được lấy ở vị trí thứ 48 sau khi sắp 50 thời gian tăng dần.

**Những thành phần chưa được đo**

Đồng hồ không bao gồm đọc tệp ban đầu, trích xuất tiếng Việt, nạp ONNX, truyền dữ liệu giữa isolate và dựng khung hình. Phép chạy dùng Python trên máy tính nên chỉ mô tả chi phí của bộ tham chiếu trên môi trường này. Nó chưa cho biết người dùng phải đợi bao lâu từ lúc bấm tìm tới khi nhìn thấy danh sách trên điện thoại.

Một thử nghiệm tiếp theo cần ghi riêng thời điểm mở mô hình, kết thúc suy luận và hoàn tất khung hình đầu tiên có kết quả để xác định đúng khâu gây chậm.

*Môi trường Windows 11 và Python 3.14.15. Số liệu làm tròn tới hai chữ số thập phân.*

<a id="m287"></a>

#### 3.5.5 Kết quả kiểm thử Flutter

Lệnh flutter test --no-pub --reporter expanded sử dụng các phụ thuộc hiện có trên máy. Bộ chạy kết thúc với mã thoát 1. Nhật ký tổng kết ghi nhận 20 ca đạt, 2 ca bị bỏ qua và 3 lỗi khi tải tệp kiểm thử. Vì các tệp lỗi chưa chạy hết, không thể lấy tổng ba nhóm làm mẫu số để tính tỷ lệ đạt của cả dự án.

<a id="m289"></a>

**Bảng 31. Kết quả chạy kiểm thử trên môi trường hiện tại**

| Tệp hoặc nhóm | Kết quả quan sát |
| --- | --- |
| off_route_monitor_test.dart | Các ca hình học và chuyển trạng thái chạy thành công. |
| Kiểm thử ONNX gốc | Hai ca phụ thuộc cờ TEST_NATIVE_ONNX bị bỏ qua. |
| ai_assistant_test.dart | Không tải được do lỗi biên dịch. |
| first_aid_page_test.dart | Không tải được do lỗi biên dịch. |
| widget_test.dart | Không tải được do lỗi biên dịch. |

**Phân tích nhật ký**

Mã truy cập waypoint truyền trường category nhưng WaypointsCompanion trong tệp sinh hiện có chưa nhận tham số này. Nhật ký cũng báo không tìm thấy readStream trên PlatformFile. Hai lỗi chỉ ra nhu cầu kiểm tra sự tương thích giữa lược đồ, mã sinh và phiên bản thư viện đang được nạp.

**Cách xác minh lại**

Trong bản làm việc riêng, khôi phục phụ thuộc theo tệp khóa, sinh lại mã Drift và kiểm tra phần đọc tệp GPX với phiên bản file_picker thực tế. Chạy lại cùng lệnh trước khi bật cờ kiểm thử ONNX trên môi trường có thư viện gốc. Cần giữ riêng nhật ký mỗi lần để phân biệt lỗi thiết lập với lỗi hành vi.

*Kết quả gắn với môi trường hiện tại. Chưa có kết luận bộ kiểm thử đạt trên bản dựng sạch.*

<a id="m295"></a>

#### 3.5.6 Kế hoạch kiểm tra trên thiết bị thật

Các phép thử dưới đây nhằm thu thập bằng chứng còn thiếu trước khi đánh giá khả năng sử dụng ngoài trời. Mỗi lần thử cần ghi mã bản dựng, mẫu máy, phiên bản hệ điều hành, độ sáng, trạng thái mạng, quyền vị trí và dung lượng trống. Dữ liệu mô phỏng phải có dấu nhận biết khi đặt cạnh dữ liệu cảm biến.

<a id="m297"></a>

**Bảng 32. Các kịch bản cần kiểm tra trên điện thoại**

| Mã | Thao tác | Bằng chứng cần lưu |
| --- | --- | --- |
| D1 | Tắt mạng trước khi mở ứng dụng và tra cứu. | Video thao tác, thời gian mở chi tiết, lỗi nếu có. |
| D2 | Hủy tải vùng, mở lại và tải tiếp. | Số tệp, dấu hoàn thành và ảnh vùng biên. |
| D3 | Đi theo tuyến kiểm soát rồi quay lại. | Thời gian, độ chính xác, khoảng cách và lần chuyển trạng thái. |
| D4 | Khóa màn hình trong phiên ghi. | Khoảng trống giữa điểm, số điểm và mức pin. |
| D5 | Ngắt mạng khi đang gửi một lô. | Mã còn chờ, mã được nhận và bản ghi trùng. |

**Cách đo độ trễ giao diện**

Chạy bản profile với cùng nhóm câu trên từng thiết bị. Tách lần mở mới tiến trình khỏi những lần lặp đã giữ mô hình trong bộ nhớ. Ghi thời gian từ thao tác gửi tới khung hình hiển thị kết quả, đo RAM đỉnh và đếm khung hình chậm. Không gộp các máy khác cấu hình vào một trung bình duy nhất.

**Cách đo trải nghiệm**

Sau thao tác, yêu cầu người thử diễn đạt lại ứng dụng đang dùng nguồn vị trí nào và dữ liệu nào đã gửi đi. Nếu câu trả lời sai dù thao tác hoàn tất, giao diện còn vấn đề về truyền đạt trạng thái.

*Đây là kế hoạch thử nghiệm. Chưa có số liệu pin, RAM hoặc độ trễ thực địa được xác nhận.*

<a id="m303"></a>

## KẾT LUẬN

<a id="m304"></a>

### 1. Kết quả đạt được

TrekGuard AI đã tổ chức được hai luồng xử lý có thể kiểm tra độc lập. Luồng tra cứu biến mô tả thành các nhãn có thể hiệu chỉnh trước khi tìm tài liệu. Luồng điều hướng so sánh vị trí với tuyến dự kiến và duy trì trạng thái qua nhiều lần đo. Cả hai đều có bước kiểm tra đầu vào trước khi đưa ra kết quả.

<a id="m306"></a>

**Bảng 33. Tổng hợp kết quả và phạm vi đã kiểm tra**

| Mục tiêu | Bằng chứng hiện có | Phần cần hoàn thiện |
| --- | --- | --- |
| Tra cứu tại máy | Kho 36 tài liệu nhất quán, bộ xếp hạng chạy được. | Kiểm chứng toàn luồng và thẩm định tài liệu. |
| Nhận biết lệch tuyến | Bộ kiểm thử hình học và trạng thái. | Đo báo sai và độ trễ trên đường thực. |
| Duy trì dữ liệu | Lược đồ Drift và cơ chế ghi trước. | Xác nhận đồng bộ điểm và mốc. |
| Đa nền tảng | Mã Flutter có cấu trúc Android và iOS. | Đối chiếu bản cài và quyền trên từng hệ điều hành. |

**Bài học về đánh giá AI**

Kết quả tuyệt đối trên đầu vào đã gắn nhãn có thể cùng tồn tại với sai sót ở bộ trích xuất. Việc tách phép đo theo công đoạn giúp lựa chọn đúng nơi cần cải thiện. Với dữ liệu hiện tại, mở rộng các trường hợp ngoài miền và kiểm tra phủ định sẽ cung cấp thêm thông tin mà việc lặp lại cùng bộ nhãn khó mang lại.

**Bài học về trạng thái**

Một cờ đã đồng bộ có thể sai nếu được cập nhật quá sớm. Tương tự, màn hình có tọa độ chưa chắc đang nhận được vị trí mới. Các nhãn trạng thái trên giao diện cần truy ngược được tới một sự kiện có thể quan sát và kiểm thử.

<a id="m311"></a>

### 2. Hạn chế

<a id="m312"></a>

#### 2.1 Hạn chế về nền tảng và thiết bị

Trong lần chạy Flutter, ba tệp kiểm thử chưa tải được và hai ca phụ thuộc thư viện ONNX gốc bị bỏ qua. Nhóm chưa có đủ số liệu để so sánh RAM, pin và thời gian phản hồi trên Android với iOS. Một chuỗi điểm giả lập chỉ kiểm tra được logic chuyển trạng thái, chưa phản ánh tình trạng mất tín hiệu khi di chuyển dưới tán cây.

<a id="m314"></a>

#### 2.2 Hạn chế của dữ liệu và chức năng tra cứu

Tập câu kiểm thử chưa có bản ghi với danh sách nhãn rỗng. Khả năng xử lý câu ngoài phạm vi vì thế còn cần được đánh giá. Mặt khác, trường reviewer trong cả 36 tài liệu đều ghi yêu cầu thẩm định trước phát hành. Việc tìm đúng mã tài liệu không xác nhận tính phù hợp của nội dung đối với một trường hợp thực tế.

<a id="m316"></a>

#### 2.3 Hạn chế về đồng bộ và thông tin SOS

Luồng đồng bộ điểm GPS có thể đánh dấu bản ghi đã gửi khi chưa thực hiện bước tải lên. Phần xử lý mốc chưa hoàn chỉnh. Trang SOS còn hiển thị tọa độ mẫu, do đó nhóm chỉ sử dụng trang này để minh họa tương tác. Chưa có cơ sở để thông báo rằng người tiếp nhận cứu nạn đã nhận được yêu cầu.

<a id="m318"></a>

### 3. Hướng nghiên cứu

Ưu tiên trước mắt là tạo được bản dựng có thể tái lập. Sau đó, nhóm cần bảo đảm dữ liệu hiển thị đúng nguồn, kiểm soát quá trình gửi và hoàn thành đánh giá chuyên môn. Các cải tiến mô hình chỉ có thể được so sánh công bằng khi bộ dữ liệu, phiên bản mã và các điều kiện đo đã được ghi lại.

<a id="m320"></a>

**Bảng 34. Ưu tiên hoàn thiện và tiêu chí đánh giá**

| Ưu tiên | Công việc | Bằng chứng hoàn thành |
| --- | --- | --- |
| 1 | Đồng bộ phụ thuộc, mã sinh và kiểm thử. | Bản dựng sạch cùng nhật ký chạy đầy đủ. |
| 2 | Tách mô phỏng SOS và nguồn vị trí thật. | Hiển thị nguồn, tuổi bản đo và xác nhận gửi có căn cứ. |
| 3 | Hoàn thiện đồng bộ GPS và mốc. | Đối chiếu từng ID sau mất mạng và gửi lại. |
| 4 | Thẩm định 36 hướng dẫn. | Danh sách phiên bản, người duyệt, ngày duyệt và phạm vi sử dụng. |
| 5 | Thử nghiệm trên nhiều máy. | Bảng độ trễ, pin, RAM và lỗi theo thiết bị. |

**Hướng nghiên cứu tiếp theo**

Có thể so sánh ba cấu hình gồm từ điển đơn thuần, từ điển kết hợp TF-IDF và đầy đủ ba tầng. Với cùng tập câu, cần ghi thêm số lần phải mở E5 và thời gian chờ. Nếu phần tăng chất lượng chỉ tập trung ở một nhóm câu nhỏ, có thể nghiên cứu điều kiện gọi mô hình phù hợp hơn cho thiết bị ít bộ nhớ.

Với điều hướng, cần phát lại cùng chuỗi GPS cho nhiều cặp ngưỡng để so sánh báo sai và thời gian phát hiện. Kết quả này sẽ cung cấp căn cứ điều chỉnh tham số trước khi triển khai rộng hơn.

Chúng em xin chân thành cảm ơn quý thầy cô đã theo dõi và đóng góp ý kiến cho đề tài.

<a id="m325"></a>

## TÀI LIỆU THAM KHẢO

[1] TrekGuard Team. TrekGuard AI. Kho mã nguồn GitHub, phiên bản 7863666. https://github.com/pdthang125/Trekking/tree/7863666

[2] TrekGuard Team. README.md, docs/KIEN_TRUC_TOAN_DIEN_DU_AN.md và docs/MEMBER_TASKS.md. Mục tiêu dự án, kiến trúc dự kiến và phạm vi công việc.

[3] TrekGuard Team. lib/main.dart, lib/core/router/app_router.dart, lib/core/database/app_database.dart và lib/core/network/sync_service.dart. Khởi tạo, định tuyến, lưu trữ và đồng bộ.

[4] TrekGuard Team. lib/features/navigation/domain và lib/features/navigation/data/datasources/offline_tile_store.dart. Đọc GPX, nhận biết lệch tuyến và tải gói bản đồ.

[5] TrekGuard Team. lib/models/data và lib/models/build_assets/assets_manifest.json. Bộ nhãn, tài liệu, ma trận và các chỉ số đã lưu.

[6] TrekGuard Team. lib/models/pipeline/extractor_and_ranker.py và lib/models/src/disease_ranker.dart. Thuật toán tham chiếu và mã xếp hạng trên ứng dụng.

[7] TrekGuard Team. test/unit/features và test/widget_test.dart. Các ca thử Flutter, điều kiện bỏ qua và hành vi mong đợi.

[8] Học phần CMP3063. Capstone-Report-4-Final-Defense.md. Yêu cầu nội dung và danh mục hồ sơ bảo vệ cuối kỳ.
