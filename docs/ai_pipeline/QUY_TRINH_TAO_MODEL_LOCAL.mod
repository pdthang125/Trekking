# Quy trình tạo và đánh giá model sơ cứu ngoại tuyến

**TrekGuard AI · 17/12/2026** · [Báo cáo tính năng](TONG_QUAN_AI.md) · [Mã nguồn](../../lib/models/)

## 1. Model thực hiện công việc gì?

Ứng dụng chuyển mô tả tiếng Việt thành danh sách triệu chứng và bối cảnh để người dùng xác nhận. Bộ xếp hạng sau đó chọn tối đa năm mục từ cẩm nang tĩnh. Người dùng có thể bỏ qua phân tích văn bản và chọn thủ công.

Phần học máy sử dụng trọng số có sẵn của [multilingual-e5-small](https://huggingface.co/intfloat/multilingual-e5-small). Nhóm xây dựng tập câu, chỉ mục, quy tắc phủ định, ngưỡng truy hồi và bộ xếp hạng. Bản đang tích hợp không huấn luyện lại E5 hay sử dụng PhoBERT. Groq hỗ trợ sinh dữ liệu trong giai đoạn chuẩn bị. Khi chạy trên điện thoại, bộ sơ cứu hoạt động độc lập với Groq. Người dùng có thể bật thêm Groq trong tab chat.

## 2. Dữ liệu đầu vào

Các tệp dưới đây nằm trong [lib/models/data](../../lib/models/data/).

| Tệp | Nội dung và vai trò |
|---|---|
| `symptoms.json` | 68 triệu chứng, 10 bối cảnh, 544 từ hoặc cụm đồng nghĩa và 471 câu mẫu |
| `diseases.json`, `matrix.csv` | 36 tình huống, 16 mục có cờ nguy hiểm và 215 liên kết tình huống–nhãn theo tần suất |
| `first_aid.json` | 36 bài, gồm cảnh báo, các bước, điều cần tránh, điều kiện di tản, nguồn và trường người duyệt |
| `groq_generated_raw.json` | Checkpoint cho 78 nhãn để tránh gọi lại các mục đã sinh |
| `generated_compound_negated.jsonl` | 312 câu ghép hoặc phủ định cần gán nhãn thủ công, tách khỏi câu mẫu khẳng định |
| `review_phrases.csv` | Bảng rà soát câu mẫu. Tại thời điểm kiểm tra chưa có dòng nào đánh dấu phê duyệt |
| `dev_text.jsonl` | 150 câu dùng để chọn ngưỡng |
| `test_text.jsonl` | 242 câu kiểm thử nhận diện. Mỗi nhãn gồm ID và trạng thái phủ định |
| `test_rank.jsonl` | 180 ca xếp hạng từ các ID cho sẵn, mỗi tình huống có 5 ca |

## 3. Chuẩn bị và kiểm tra dữ liệu

Từ thư mục gốc, kích hoạt môi trường Python rồi chuyển vào thư mục pipeline.

```powershell
python -m pip install -r lib/models/pipeline/requirements.txt
Set-Location lib/models/pipeline
python 01_generate_phrases_groq.py --dry-run
```

**Tùy chọn sinh thêm câu.** Chỉ cần khóa Groq trong biến môi trường của tiến trình Python khi gọi API. Kiểm tra model khả dụng trước. Ví dụ sau dùng GPT-OSS 120B. Checkpoint hiện tại đã có 78 nhãn nên chương trình bỏ qua chúng nếu không có `--overwrite`. Lệnh `--merge` có thể đưa lại câu đã lọc trước đó, vì vậy hãy thực nghiệm trên bản sao dữ liệu khi muốn giữ bộ hiện tại.

```powershell
python 01_generate_phrases_groq.py --list-models
python 01_generate_phrases_groq.py --model openai/gpt-oss-120b --limit 2
python 01_generate_phrases_groq.py --model openai/gpt-oss-120b --merge
```

Các nhóm câu ngắn, không dấu và mô tả gián tiếp được gộp theo ID. Câu ghép và phủ định được lưu riêng. Script 02 kiểm tra ID, quan hệ, cờ nguy hiểm, trường bắt buộc và độ phủ câu mẫu. Khi lọc, script loại trùng sau chuẩn hóa rồi so sánh trong từng nhãn với ngưỡng cosine lớn hơn 0,90.

```powershell
python 02_clean_and_validate_data.py --dedup --use-embeddings --apply --export-review
python 02_clean_and_validate_data.py
```

**Vấn đề cần xử lý trước khi phát hành.** Sau lọc, 78/78 nhãn chỉ còn 2–12 câu mỗi nhãn. Script 02 yêu cầu ít nhất 25 câu, do đó báo lỗi khi chạy lại. Cần bổ sung cách diễn đạt độc lập, kiểm tra nghĩa và phủ định, ghi quyết định vào bảng rà soát, sửa `symptoms.json`, sau đó chạy lại kiểm tra. Xuất lại CSV sẽ ghi đè bảng rà soát, cần lưu riêng các đánh giá đã có.

Để kiểm tra rò rỉ riêng khi độ phủ chưa đạt, có thể gọi trực tiếp hàm kiểm tra của script 02. Lần kiểm tra này ghi nhận **0 câu trùng sau chuẩn hóa** và **0 câu có cosine TF-IDF lớn hơn 0,92** giữa `test_text` và `symptoms.phrases`. Phép kiểm tra này không loại trừ mọi trường hợp trùng về ngữ nghĩa.

```powershell
python -c "import config, importlib, json; importlib.import_module('02_clean_and_validate_data').check_data_leakage(json.loads(config.SYMPTOMS_PATH.read_text(encoding='utf-8')))"
```

## 4. Trích xuất và chọn ngưỡng

Chạy từ dữ liệu hiện có bằng lệnh `python 03_tune_and_evaluate.py`. Thêm `--local-only` nếu đã có E5 trong bộ nhớ đệm. Script thử các cặp ngưỡng trên tập phát triển, đánh giá trên các tập kiểm thử rồi ghi [tuned_config.json](../../lib/models/pipeline/tuned_config.json).

Sau chuẩn hóa Unicode tiếng Việt, mở rộng viết tắt và tách mệnh đề, bộ trích xuất xác định phạm vi phủ định. Chẳng hạn, trong câu “đau đầu nhưng không buồn nôn”, hai nhãn có trạng thái khác nhau. Mỗi mệnh đề lần lượt đi qua các tầng cho đến khi tìm được kết quả.

| Tầng | Phương pháp | Cấu hình xuất |
|---|---|---|
| 1 | Từ điển, biểu thức chính quy, ưu tiên cụm dài và tránh chồng lấn | Có dấu và không dấu |
| 2 | TF-IDF trên chuỗi con 3–5 ký tự, so khớp cosine | 2.008 mục, 6.682 đặc trưng, ngưỡng 0,58 |
| 3 | E5 so sánh câu có tiền tố `query: ` với 1.093 mục có tiền tố `passage: ` | Vector 384 chiều, ngưỡng 0,90 |

Với tầng 2 và 3, bộ trích xuất giữ tối đa hai nhãn nếu cả hai vượt ngưỡng và điểm cách nhau không quá 0,05. Khi một nhãn xuất hiện nhiều lần, ưu tiên tầng có số thứ tự nhỏ hơn, sau đó ưu tiên điểm cao hơn trong cùng tầng.

Sau bước xác nhận, thuật toán cộng điểm log theo trọng số tần suất và trạng thái có hoặc không của từng nhãn. Cấu hình hiện dùng hệ số làm trơn 0,02 và cộng 0,5 điểm cho mục nguy hiểm khớp ít nhất hai nhãn hiện diện. Khi bật lọc mặc định, ứng dụng loại trường hợp thiếu bối cảnh bắt buộc, không khớp nhãn hiện diện nào ở mức `very_common` hoặc có điểm bằng chứng dưới 1,5. Điểm nội bộ chỉ phục vụ xếp hạng.

Ở tab chat, trước khi người dùng xác nhận, thẻ gợi ý còn cần ít nhất hai nhãn hiện diện khớp với mục trong cẩm nang. Đây là quy tắc thận trọng của giao diện, chưa qua đánh giá lâm sàng. Chẳng hạn, “chóng mặt, buồn nôn” từng dẫn tới thẻ đau ngực vì hai nhãn này cũng có trong hàng tương ứng của ma trận. Ca kiểm thử mới yêu cầu ứng dụng hỏi thêm thông tin. Cụm “dưới nắng” và cách diễn đạt “trẹo mắt cá chân” được bổ sung vào quy tắc nhận diện bối cảnh ở cả Python và Dart.

## 5. Xuất và đóng gói

```powershell
python 04_export_onnx_and_assets.py
Set-Location ../../..
flutter pub get
dart run build_runner build
```

Lần đầu xuất cần tải trọng số E5. Khi đã có cache có thể dùng `--local-only`. Script tạo mô hình ONNX với phép lấy trung bình có mặt nạ và chuẩn hóa L2, lượng tử hóa động trọng số, xuất từ vựng SentencePiece và tính trước các vector bằng bản INT8. Mỗi vector được nén riêng, với hệ số tỉ lệ để phục hồi điểm tương đồng.

| Thành phần trong `lib/models/build_assets/` | Vai trò |
|---|---|
| `e5_small_int8.onnx` | 118.155.211 byte, khoảng 112,7 MiB. Nhỏ hơn 74,88% so với tệp trung gian FP32 470.290.202 byte |
| `sp_vocab.json` | 250.002 mục SentencePiece, giới hạn 128 token |
| `tfidf_index.bin`, `symptom_embeddings_int8.bin` | Chỉ mục ký tự và bảng vector |
| `assets_manifest.json` | Thứ tự ID, ngưỡng và tham số xếp hạng |
| `parity_test_cases.json` | 100 câu đối chiếu Python–Dart, chỉ dùng cho kiểm thử |

Flutter nạp bốn tệp dữ liệu chính và năm tài nguyên chạy model đã khai báo trong [pubspec.yaml](../../pubspec.yaml). Cần xuất lại đồng bộ khi thay dữ liệu hoặc đổi thứ tự nhãn. Tệp FP32 và thư mục tokenizer tạm có thể dọn sau khi đối chiếu. Kho mã lưu tệp ONNX bằng Git LFS. Khi dùng bộ tài nguyên có sẵn, chạy `git lfs pull` tại thư mục gốc và chuyển đến mục 6. Chỉ xuất lại khi cần tái tạo bộ tài nguyên.

## 6. Kiểm chứng và kết quả

Chạy kiểm thử từ thư mục gốc. Trên Windows với Pub Cache mặc định, thêm đường dẫn DLL để kiểm tra cả ONNX thật.

```powershell
flutter test lib/models/test/first_aid_pipeline_test.dart test/unit/features/first_aid test/unit/features/ai_assistant
$env:Path = "$env:LOCALAPPDATA\Pub\Cache\hosted\pub.dev\onnxruntime-1.4.1\windows;$env:Path"
flutter test --dart-define=TEST_NATIVE_ONNX=true --reporter expanded lib/models/test/first_aid_pipeline_test.dart test
```

Mỗi dự đoán được tính là đúng khi cả ID và trạng thái phủ định khớp nhãn tham chiếu. Precision đo tỷ lệ đúng trong các dự đoán. Recall đo tỷ lệ nhãn tham chiếu tìm được. F1 là trung bình điều hòa của hai tỷ lệ này.

| Phép đo | Python, tập phát triển | Python, tập kiểm thử | Flutter Windows, ONNX INT8, tập kiểm thử |
|---|---:|---:|---:|
| Số câu | 150 | 242 | 242 |
| Precision | 87,70% | 91,03% | 89,39% |
| Recall | 85,49% | 88,50% | 89,05% |
| F1 | 86,58% | 89,75% | 89,22% |
| Phủ định bị nhận nhầm là hiện diện | 4/47 | 2/97 | 2/97 |

Flutter nhận đúng 480 nhãn, thêm sai 57 và bỏ sót 59. Ba tầng đóng góp lần lượt 430, 84 và 23 nhãn dự đoán. Trên 100 câu đối chiếu, token và mặt nạ khớp Python, tích vô hướng của từng cặp vector chuẩn hóa đều lớn hơn 0,99. Việc khớp tokenizer không bảo đảm hai bộ trích xuất cho cùng kết quả trên mọi mệnh đề.

Trên 180 ca có sẵn nhãn triệu chứng, cả Python và Flutter xếp đúng mục tiêu ở vị trí đầu tiên. Đây là phép đo riêng của bộ xếp hạng. **Không thể suy ra độ chính xác lâm sàng hoặc độ chính xác toàn luồng từ kết quả này.** Recall trên Flutter còn thiếu 0,95 điểm phần trăm so với mục tiêu 90%. Cần đo thêm trên thiết bị thật, tình huống do người dùng độc lập mô tả và nội dung đã được chuyên gia thẩm định.
