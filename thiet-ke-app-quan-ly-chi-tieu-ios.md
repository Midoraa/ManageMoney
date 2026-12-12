# Tài Liệu Thiết Kế Chi Tiết: ManageMoney — Ứng Dụng Quản Lý Chi Tiêu Cá Nhân (iOS)

> **Tên ứng dụng:** ManageMoney  
> **Phiên bản:** 1.0  
> **Nền tảng:** iOS 17.0+ (tối ưu cho iPhone, hỗ trợ Dark Mode, Dynamic Type, ProMotion 120Hz)  
> **Ngôn ngữ thiết kế:** Apple Human Interface Guidelines (HIG) – Tối giản, trực quan, ưu tiên thao tác một tay.

---

## 1. Tổng Quan Sản Phẩm (Product Overview)

### 1.1. Mục tiêu & Giá trị cốt lõi
Ứng dụng giúp người dùng kiểm soát dòng tiền cá nhân một cách nhẹ nhàng và bền vững, giải quyết rào cản lớn nhất của các app quản lý chi tiêu hiện nay: **sự lười ghi chép do thao tác rườm rà**.

4 trụ cột cốt lõi:
1. **Ghi chép siêu tốc (< 3 giây):** Tối ưu hoàn toàn cho ngón cái (Thumb Zone), giảm tối đa số lần chạm để nhập xong một khoản chi.
2. **Trực quan & Dễ hiểu:** Nhìn là biết ngay hôm nay còn tiêu được bao nhiêu, tháng này đang tiêu nhanh hay chậm hơn ngân sách.
3. **Bản địa hóa tối ưu cho người Việt:** Hỗ trợ phím `000`, đơn vị VND, danh mục sát thực tế (ăn sáng, cà phê, gửi xe, Grab, ví điện tử MoMo/ZaloPay...).
4. **Riêng tư & Hoạt động ngoại tuyến (Offline-first):** Dữ liệu lưu cục bộ trên máy, đồng bộ riêng tư qua iCloud cá nhân, không bắt buộc tạo tài khoản hay liên kết ngân hàng.

### 1.2. Đối tượng người dùng mục tiêu
- Sinh viên, người mới đi làm muốn hình thành thói quen theo dõi chi tiêu hằng ngày.
- Người đi làm có nhiều nguồn tiền (tiền mặt, tài khoản ngân hàng, thẻ tín dụng, ví điện tử) cần quản lý tập trung.
- Người muốn đặt ngân sách chi tiêu và tích lũy cho mục tiêu tài chính (du lịch, mua sắm, quỹ dự phòng).

---

## 2. Kiến Trúc Thông Tin & Điều Hướng (Information Architecture)

### 2.1. Cấu trúc Thanh Điều Hướng (Tab Bar)
Sử dụng cấu trúc **4 Tab + 1 Nút Thêm Nhanh (`+`) nổi bật** ở vị trí dễ với ngón cái nhất (trung tâm Tab Bar hoặc góc dưới bên phải dạng Floating Action Button - ưu tiên đặt nút `+` ở giữa Tab Bar để cân đối cho cả người thuận tay trái và tay phải).

| Vị trí | Mục | Icon (SF Symbols) | Chức năng chính |
| :--- | :--- | :--- | :--- |
| Tab 1 | **Tổng quan** | `house.fill` | Số dư tổng, danh sách ví, tiến độ ngân sách tháng, 5 giao dịch gần nhất |
| Tab 2 | **Sổ thu chi** | `list.bullet.rectangle.portrait` | Danh sách giao dịch theo ngày/tháng, chế độ xem Lịch (Calendar), tìm kiếm & lọc |
| Giữa | **Thêm (`+`)** | `plus.circle.fill` | Mở ngay bảng **Nhập giao dịch siêu tốc** (Modal Sheet) từ bất kỳ màn hình nào |
| Tab 3 | **Ngân sách** | `chart.bar.doc.horizontal` | Quản lý hạn mức chi tiêu theo danh mục, giao dịch định kỳ, mục tiêu tiết kiệm |
| Tab 4 | **Báo cáo** | `chart.pie.fill` | Biểu đồ thu/chi, cơ cấu danh mục, xu hướng dòng tiền, so sánh giữa các tháng |

> **Cài đặt (Settings):** Đặt ở biểu tượng bánh răng/hồ sơ góc trên phải của tab **Tổng quan** để giữ Tab Bar gọn gàng, không lãng phí vị trí quý giá cho mục ít dùng.

### 2.2. Sơ đồ luồng điều hướng

```mermaid
flowchart TD
    Launch["Mở App (Face ID / Touch ID)"] --> TabBar["Tab Bar Chính"]

    TabBar --> T1["Tab 1: Tổng quan"]
    TabBar --> T2["Tab 2: Sổ thu chi"]
    TabBar --> QuickAdd["Nút (+): Nhập giao dịch siêu tốc"]
    TabBar --> T3["Tab 3: Ngân sách & Mục tiêu"]
    TabBar --> T4["Tab 4: Báo cáo"]

    T1 --> Wallets["Quản lý Ví & Chuyển khoản"]
    T1 --> Settings["Cài đặt / Danh mục / Sao lưu"]
    T2 --> TxDetail["Chi tiết / Sửa giao dịch"]
    T2 --> CalView["Xem dạng Lịch (Heatmap)"]
    T2 --> Filter["Tìm kiếm & Lọc nâng cao"]
    T3 --> BudgetDetail["Chi tiết Ngân sách"]
    T3 --> Recurring["Giao dịch định kỳ"]
    T3 --> Goals["Mục tiêu tiết kiệm"]
    T4 --> CatReport["Phân tích theo Danh mục"]
    T4 --> Export["Xuất CSV / PDF"]
```

---

## 3. Đặc Tả Chức Năng Chi Tiết (Functional Specifications)

### 3.1. Nhập Giao Dịch Siêu Tốc (Quick Entry) — *Trọng tâm UX*
- **3 loại giao dịch:**
  - **Chi tiêu (Expense):** Mặc định mở sẵn (chiếm ~85% nhu cầu hằng ngày).
  - **Thu nhập (Income):** Lương, thưởng, hoàn tiền...
  - **Chuyển khoản (Transfer):** Chuyển tiền giữa các ví (vd: Rút ATM từ Ngân hàng sang Tiền mặt, hoặc Trả dư nợ Thẻ tín dụng) — *không tính vào tổng thu/chi tháng để tránh sai lệch báo cáo*.
- **Bàn phím số tích hợp máy tính:**
  - Có sẵn các phép tính `+`, `-`, `×`, `÷` (tiện tính nhanh khi đi ăn chia tiền hoặc mua nhiều món).
  - Phím tắt `000` (gõ `45` + `000` = `45.000đ` chỉ với 3 chạm).
  - Nút `Lưu` tích hợp ngay trên bàn phím (màu nổi bật) để không phải với tay lên góc trên màn hình.
- **Gợi ý thông minh (Smart Suggestions):**
  - Tự động đẩy 4–6 danh mục hay dùng nhất lên hàng đầu.
  - Gợi ý theo khung giờ (6h–9h gợi ý *Ăn sáng, Cà phê*; 11h–13h gợi ý *Ăn trưa*).
  - Gợi ý ghi chú nhanh dựa trên lịch sử của danh mục đang chọn (vd: chọn *Di chuyển* → hiện chip gợi ý `Đổ xăng`, `Gửi xe`, `Grab`).
- **Thông tin mở rộng (ẩn gọn trong thanh công cụ ngang, chỉ chạm khi cần):**
  - **Ngày/Giờ:** Mặc định *Hôm nay*, có nút chọn nhanh *Hôm qua* hoặc mở lịch.
  - **Ví thanh toán:** Mặc định chọn ví dùng gần nhất.
  - **Ghi chú & Thẻ (Tags):** Hỗ trợ gắn nhiều tag như `#dulich`, `#congtac`, `#tet2026`.
  - **Ảnh hóa đơn + Quét OCR:** Chụp hóa đơn hoặc chọn từ Thư viện ảnh. Sử dụng **Apple Vision Framework** (chạy trực tiếp trên máy) để trích xuất nhanh tổng tiền và ngày giao dịch.
  - **Ghi chú chia tiền / Nợ:** Đánh dấu khoản chi hộ (phải thu) hoặc vay tạm để theo dõi hoàn trả.

### 3.2. Quản Lý Ví & Tài Khoản (Wallets)
- **Các loại ví hỗ trợ:**
  1. Tiền mặt
  2. Tài khoản ngân hàng
  3. Ví điện tử (MoMo, ZaloPay, VNPay, ShopeePay...)
  4. Thẻ tín dụng (có thêm: *Hạn mức tín dụng*, *Ngày sao kê*, *Ngày đến hạn thanh toán*, nhắc thanh toán dư nợ)
  5. Tiết kiệm / Đầu tư
- **Tính năng quản lý:**
  - Tùy chọn **"Tính vào tổng số dư"**: Cho phép tách các ví tiết kiệm/quỹ dự phòng khỏi số tiền khả dụng hằng ngày.
  - **Điều chỉnh số dư nhanh:** Nhập số tiền thực tế đang có → App tự động tạo giao dịch *Điều chỉnh số dư* cho phần chênh lệch.
  - **Đa tiền tệ:** Mặc định VND; hỗ trợ tạo ví ngoại tệ (USD, EUR, JPY...) và tự động quy đổi về tiền tệ chính khi xem tổng quan.

### 3.3. Quản Lý Danh Mục (Categories)
- **Hệ thống 2 cấp:** Danh mục cha → Danh mục con (tối đa 2 cấp để không rối).
- **Bộ danh mục mặc định tối ưu sẵn:**
  - *Chi tiêu:* Ăn uống (Ăn sáng, Ăn trưa/tối, Cà phê/Trà sữa, Đi chợ), Di chuyển (Xăng xe, Gửi xe, Grab/Taxi, Bảo dưỡng), Nhà cửa (Tiền nhà, Điện/Nước/Internet), Mua sắm, Giải trí, Sức khỏe, Giáo dục, Gia đình & Hiếu hỉ, Khác.
  - *Thu nhập:* Lương, Thưởng, Thu nhập phụ/Freelance, Đầu tư/Lãi suất, Được tặng, Khác.
- **Tùy biến:** Thêm/sửa/ẩn danh mục, chọn icon (bộ SF Symbols hoặc Emoji), chọn màu sắc, kéo-thả sắp xếp thứ tự ưu tiên.

### 3.4. Ngân Sách & Cảnh Báo Thông Minh (Budgets)
- Thiết lập **Ngân sách tổng tháng** và **Ngân sách riêng từng danh mục** (hoặc nhóm danh mục).
- **Thanh tiến độ có vạch nhịp độ (Pace Indicator):**
  - Hiển thị một vạch dọc nhỏ đánh dấu ngày hiện tại trong tháng (vd: ngày 15/30 = 50% tháng).
  - Nếu đã tiêu 70% ngân sách khi mới giữa tháng → Thanh chuyển màu vàng/cam kèm thông báo *"Bạn đang tiêu nhanh hơn tiến độ"*.
- **Gợi ý mức chi an toàn hằng ngày:** Tự động tính `Số tiền còn lại / Số ngày còn lại trong tháng` (vd: *"Còn 185.000đ/ngày cho 12 ngày tới"*).
- **Cảnh báo (Local Notification):** Thông báo khi chạm mốc **80%**, **100%**, và khi **vượt ngân sách**.
- **Chuyển số dư (Rollover):** Tùy chọn cộng dồn phần dư (hoặc trừ phần âm) của tháng trước sang tháng sau.

### 3.5. Giao Dịch Định Kỳ & Nhắc Hóa Đơn (Recurring)
- Tạo lịch lặp theo: Hằng ngày, Hằng tuần, Hằng tháng (hỗ trợ "ngày cuối tháng"), Hằng năm.
- Áp dụng cho cả khoản chi (tiền nhà, điện nước, 4G, Netflix, iCloud, trả góp) và khoản thu (lương cố định).
- **2 chế độ thực thi:**
  - *Tự động ghi sổ:* Đúng ngày app tự tạo giao dịch và gửi thông báo.
  - *Nhắc xác nhận:* Gửi thông báo trước 1–3 ngày, người dùng bấm "Xác nhận" (có thể sửa lại số tiền nếu hóa đơn điện/nước thay đổi theo tháng).

### 3.6. Mục Tiêu Tiết Kiệm (Savings Goals)
- Tạo hũ mục tiêu với: Tên mục tiêu, Ảnh/Icon, Số tiền đích, Ngày hoàn thành dự kiến.
- Tự động tính số tiền cần nạp mỗi tuần/tháng để đạt đích đúng hạn.
- Hỗ trợ nạp tiền vào mục tiêu (tạo bút toán chuyển khoản từ ví chính sang hũ mục tiêu) và theo dõi % hoàn thành.

### 3.7. Báo Cáo & Phân Tích (Analytics)
- Chọn linh hoạt khung thời gian: Tuần này, Tháng này, Quý này, Năm nay, hoặc Khoảng ngày tùy chỉnh.
- **Hệ thống biểu đồ trực quan (Swift Charts):**
  1. **Tóm tắt dòng tiền:** Tổng Thu, Tổng Chi, Chênh lệch ròng (Tiết kiệm được).
  2. **Biểu đồ Donut cơ cấu chi tiêu:** Chạm vào từng lát cắt để xem số tiền & % của danh mục; nhấn vào danh mục để xem danh sách giao dịch chi tiết.
  3. **Biểu đồ cột so sánh Thu – Chi:** Theo 6 tháng hoặc 12 tháng gần nhất.
  4. **Biểu đồ đường xu hướng chi tiêu:** So sánh lũy kế chi tiêu tháng này với tháng trước.
- **Nhận xét tự động (Smart Insights):**
  - *"Chi tiêu tháng này giảm 8% (-950.000đ) so với tháng trước."*
  - *"Ngày bạn tiêu nhiều nhất là Thứ 7 (trung bình 420.000đ/ngày)."*
  - *"Top 3 khoản chi lớn nhất tháng."*
- **Xuất báo cáo:** Xuất file `.CSV` (để mở bằng Excel/Numbers) hoặc báo cáo tổng kết tháng dạng `.PDF`.

### 3.8. Tìm Kiếm & Lọc Nâng Cao
- Tìm kiếm tức thì (real-time) theo ghi chú, tên danh mục, tên thẻ tag.
- Bộ lọc kết hợp nhiều tiêu chí: Loại giao dịch, Danh mục, Ví, Thẻ tag, Khoảng ngày, Khoảng số tiền (từ – đến), Có đính kèm ảnh hóa đơn.
- Hiển thị ngay **Tổng thu / Tổng chi / Số lượng giao dịch** của kết quả đang lọc (rất tiện để tổng kết chi phí một chuyến du lịch bằng cách lọc theo tag `#dalat`).

### 3.9. Tích Hợp Sâu Hệ Sinh Thái iOS (Điểm Khác Biệt Tiện Lợi)
- **Widgets (Home Screen & Lock Screen):**
  - *Small Widget:* Số tiền còn lại hôm nay / Ngân sách tháng + chạm vào mở thẳng màn hình Nhập nhanh.
  - *Medium Widget:* Số dư + 3 nút tắt thêm nhanh theo danh mục hay dùng (vd: `+ Ăn uống`, `+ Cà phê`, `+ Di chuyển`).
  - *Lock Screen Widget:* Vòng tròn tiến độ ngân sách tháng và nút mở nhanh không cần tìm icon app.
- **Control Center (iOS 18+):** Thêm nút "Ghi chi tiêu nhanh" trực tiếp vào Trung tâm điều khiển hoặc màn hình khóa.
- **Siri, Shortcuts & Action Button (App Intents):**
  - Hỗ trợ phím **Action Button** (iPhone 15 Pro trở lên) hoặc **Chạm mặt lưng (Back Tap)** để mở ngay Quick Entry ở bất cứ đâu.
  - Ra lệnh Siri / Shortcuts: *"Ghi chi 50.000đ ăn sáng"*.
  - **Tự động hóa Apple Pay:** Cung cấp mẫu Shortcut cho phép khi thanh toán bằng Apple Pay, iOS tự động kích hoạt ghi nhận số tiền và tên cửa hàng vào app.
- **Haptic Feedback:** Phản hồi rung tinh tế chuẩn `UIImpactFeedbackGenerator` khi gõ bàn phím số, chọn danh mục, lưu thành công (`.success`), hoặc cảnh báo vượt ngân sách (`.warning`).

### 3.10. Bảo Mật, Riêng Tư & Đồng Bộ
- **Khóa ứng dụng:** Face ID / Touch ID / Mã PIN dự phòng; tự động làm mờ màn hình khi ở trình đa nhiệm (App Switcher).
- **Chế độ riêng tư (Privacy Mode):** Chạm đúp vào khu vực số dư (hoặc bật công tắc mắt) để ẩn toàn bộ con số thành `••••••` khi mở app ở nơi đông người.
- **Đồng bộ iCloud (CloudKit):** Tự động đồng bộ dữ liệu mã hóa giữa các thiết bị Apple cùng Apple ID, không lưu dữ liệu tài chính lên máy chủ bên thứ ba.
- **Sao lưu & Khôi phục:** Xuất/nhập file backup `.json` đầy đủ (hoặc `.csv`), hỗ trợ khôi phục khi đổi máy.

---

## 4. Thiết Kế Trải Nghiệm Người Dùng & Thao Tác Tiện Lợi (UX & UI)

### 4.1. Luồng thao tác "3 Giây - 1 Tay" (Golden Flow)
Mọi thành phần tương tác chính của màn hình Nhập giao dịch đều nằm ở **nửa dưới màn hình (vùng dễ chạm của ngón cái)**:

1. **Chạm 1:** Bấm nút `+` ở giữa Tab Bar (hoặc từ Widget/Action Button).
2. **Chạm 2:** Gõ số tiền trên bàn phím số tích hợp (vd: `3` `5` `000`).
3. **Chạm 3:** Chạm 1 lần vào icon danh mục (vd: `Cà phê`) → Bấm nút `Lưu` (hoặc bật chế độ *"Tự lưu sau khi chọn danh mục"* nếu đã nhập tiền).

> **Tổng thời gian:** 2–3 giây, không cần dùng tay thứ hai, không phải kéo cuộn màn hình.

### 4.2. Cử chỉ (Gestures) chuẩn iOS
- **Vuốt sang trái (Swipe Left)** trên 1 dòng giao dịch:
  - *Nhân bản (Duplicate):* Tạo nhanh giao dịch giống hệt cho ngày hôm nay (cực tiện cho các khoản lặp lại như gửi xe, cà phê sáng).
  - *Xóa (Delete):* Xóa kèm thanh Undo (Hoàn tác trong 5 giây) để tránh xóa nhầm mà không cần hiện popup xác nhận phiền toái.
- **Vuốt sang phải (Swipe Right)** trên 1 dòng giao dịch: Chỉnh sửa nhanh / Đổi danh mục.
- **Nhấn giữ (Long Press / Context Menu):** Xem trước chi tiết, ảnh hóa đơn, nhân bản, chia sẻ hoặc xóa.
- **Chuyển tháng nhanh:** Vuốt ngang ở thanh tiêu đề tháng hoặc chạm để chọn nhanh tháng/năm.

### 4.3. Hệ thống thiết kế giao diện (UI Design System)
> Xem chi tiết đầy đủ bộ quy chuẩn tokens, kích thước, component, haptic và checklist tại [bo-rule-giao-dien-ios.md](./bo-rule-giao-dien-ios.md).

- **Bảng màu ngữ nghĩa (Semantic Colors — Hỗ trợ Light & Dark Mode):**
  - *Màu chủ đạo (Accent):* Xanh dương Indigo (`#2563EB`) hoặc Xanh ngọc lục bảo (`#10B981`) tạo cảm giác tin cậy, hiện đại.
  - *Thu nhập / An toàn:* Xanh lá (`SystemGreen`).
  - *Chi tiêu / Vượt ngân sách:* Đỏ san hô (`SystemRed` dịu mắt, không quá gắt).
  - *Cảnh báo (80% ngân sách):* Cam vàng (`SystemOrange`).
  - *Chuyển khoản:* Xanh dương (`SystemBlue`).
  - *Nền (Surface):* Sử dụng hệ màu hệ thống (`systemBackground`, `secondarySystemGroupedBackground`) để tự động hòa hợp hoàn hảo với Dark Mode.
- **Typography:**
  - Font hệ thống **SF Pro** (tiêu đề, nội dung) và **SF Pro Rounded** (con số tổng quan thân thiện).
  - Bắt buộc dùng **Tabular Figures** (`.monospacedDigit()`) cho mọi cột số tiền để các chữ số thẳng hàng dọc tuyệt đối, giúp mắt quét nhanh độ lớn con số.
  - Hỗ trợ **Dynamic Type** (tự co giãn theo cỡ chữ hệ thống iOS).

---

## 5. Mô Tả Chi Tiết Từng Màn Hình (Wireframes)

### 5.1. Màn hình 1: Tổng quan (Dashboard)
```text
+------------------------------------------+
|  Chào buổi sáng        [👁 Ẩn số] [⚙]   |
|------------------------------------------|
|  TỔNG SỐ DƯ KHẢ DỤNG                     |
|  14.850.000 ₫                         v  |
|  Thu: +18.000.000 ₫   Chi: -3.150.000 ₫  |
|------------------------------------------|
|  VÍ CỦA TÔI                   Xem tất cả |
|  [ Tiền mặt   ] [ VCB Bank   ] [ MoMo  ] |
|  [ 1.250.000₫ ] [ 12.400.000 ] [ 1.2Tr ] |
|------------------------------------------|
|  NGÂN SÁCH THÁNG 12             Chi tiết |
|  Đã tiêu 3.15Tr / 8.00Tr (39%)           |
|  [========|-----------]  Còn 255k/ngày   |
|------------------------------------------|
|  GIAO DỊCH GẦN ĐÂY            Xem tất cả |
|  ☕ Cà phê sữa · Sáng nay      -35.000 ₫ |
|  🍜 Phở bò · Hôm nay           -55.000 ₫ |
|  ⛽ Đổ xăng · Hôm qua          -70.000 ₫ |
+------------------------------------------+
| [Tổng quan] [Sổ chi]  (+)  [Ngân sách] [BC] |
+------------------------------------------+
```

### 5.2. Màn hình 2: Nhập giao dịch siêu tốc (Quick Entry Sheet)
```text
+------------------------------------------+
|  ✕     [ Chi tiêu | Thu nhập | Chuyển ]  |
|------------------------------------------|
|                                          |
|                 45.000 ₫                 |
|             (Ví: Tiền mặt v)             |
|------------------------------------------|
|  DANH MỤC (Cuộn ngang / Lưới 2 hàng)     |
|  (🍜)    (☕)    (⛽)    (🛒)    (🏠)    |
|  Ăn uống Cà phê  Di ch.  Mua sắm Nhà cửa |
|------------------------------------------|
|  [📅 Hôm nay] [✎ Ghi chú...] [🏷 Tag] [📷]|
|  Gợi ý: [Cà phê sáng] [Trà sữa] [Ăn vặt] |
|------------------------------------------|
|  [  7  ]  [  8  ]  [  9  ]  [   ÷   ]    |
|  [  4  ]  [  5  ]  [  6  ]  [   ×   ]    |
|  [  1  ]  [  2  ]  [  3  ]  [   -   ]    |
|  [ 000 ]  [  0  ]  [  ⌫  ]  [   +   ]    |
|  [             ✓  LƯU GIAO DỊCH        ] |
+------------------------------------------+
```

### 5.3. Màn hình 3: Sổ thu chi (Transactions)
- **Thanh trên cùng:** Bộ chọn tháng (`< Tháng 12/2026 >`), nút chuyển đổi chế độ xem **Danh sách / Lịch (Calendar)**, nút **Tìm kiếm** & **Bộ lọc**.
- **Tóm tắt nhanh:** 3 chỉ số nhỏ (Thu / Chi / Còn lại) cố định dưới thanh tiêu đề.
- **Danh sách nhóm theo ngày:** Tiêu đề mỗi ngày hiển thị ngày + tổng chi trong ngày đó (vd: `Thứ 7, 12/12   -190.000 ₫`).
- **Chế độ xem Lịch (Calendar Heatmap):** Ô lịch mỗi ngày hiển thị số tiền thu (xanh) / chi (đỏ) thu gọn; chạm vào ngày nào sẽ hiện danh sách giao dịch của ngày đó ở nửa dưới màn hình.

### 5.4. Màn hình 4: Ngân sách & Mục tiêu
- Segmented Control chuyển đổi 3 mục con: **Ngân sách** | **Định kỳ** | **Mục tiêu**.
- Mỗi thẻ Ngân sách hiển thị: Icon danh mục, Số tiền đã tiêu / Hạn mức, Thanh tiến độ có vạch ngày hiện tại, Số tiền còn lại (hoặc vượt mức).
- Cảnh báo trực quan bằng màu sắc và icon ở đầu danh sách cho các danh mục sắp vượt mức.

### 5.5. Màn hình 5: Báo cáo & Thống kê
- Bộ chọn kỳ báo cáo: `Tuần` | `Tháng` | `Năm` | `Tùy chỉnh`.
- Thẻ **Nhận xét nhanh** (1–2 dòng nổi bật so sánh với kỳ trước).
- **Biểu đồ Donut** ở trên + **Danh sách xếp hạng danh mục** (sắp xếp từ cao xuống thấp kèm % và mũi tên tăng/giảm so với tháng trước).
- **Biểu đồ cột Thu – Chi** 6 tháng gần nhất.
- Nút góc trên phải: **Xuất báo cáo (CSV / PDF)**.

### 5.6. Màn hình 6: Cài đặt (Settings)
- **Tài khoản & Đồng bộ:** Trạng thái iCloud Sync, Sao lưu & Khôi phục (JSON/CSV).
- **Tùy biến dữ liệu:** Quản lý Ví, Quản lý Danh mục, Quản lý Thẻ (Tags), Tiền tệ mặc định, Ngày bắt đầu chu kỳ tháng (vd: ngày nhận lương mùng 5 hoặc mùng 10 thay vì mùng 1).
- **Trải nghiệm nhập liệu:** Bật/tắt rung (Haptics), Mặc định ví thanh toán, Chế độ tự lưu sau khi chọn danh mục, Hướng dẫn cài Shortcut Apple Pay / Action Button.
- **Bảo mật & Hiển thị:** Face ID / Passcode, Giao diện (Hệ thống / Sáng / Tối), Biểu tượng App (App Icon tùy chọn), Ngôn ngữ.

---

## 6. Kiến Trúc Kỹ Thuật & Mô Hình Dữ Liệu (iOS Native)

### 6.1. Công nghệ đề xuất (Tech Stack)
- **Ngôn ngữ & UI:** Swift 6, SwiftUI (hiệu năng cao, hỗ trợ animation mượt mà, dễ bảo trì).
- **Lưu trữ & Đồng bộ:** **SwiftData** tích hợp **CloudKit** (`NSPersistentCloudKitContainer`) — đồng bộ tự động, miễn phí hạ tầng server, hỗ trợ Offline-first tuyệt đối.
- **Biểu đồ:** **Swift Charts** (native, hỗ trợ tương tác chạm kéo tooltip mượt mà và VoiceOver).
- **Tiện ích hệ thống:** `WidgetKit` (Widgets), `AppIntents` (Siri, Shortcuts, Action Button, Control Center), `VisionKit` / `Vision` (OCR hóa đơn on-device), `LocalAuthentication` (Face ID / Touch ID).
- **Kiến trúc mã nguồn:** MVVM kết hợp Service/Repository Layer gọn nhẹ, tách biệt rõ logic tính toán tài chính khỏi giao diện để dễ viết Unit Test.

### 6.2. Sơ đồ mô hình dữ liệu (ER Diagram)

```mermaid
erDiagram
    WALLET ||--o{ TRANSACTION : "from_wallet"
    WALLET ||--o{ TRANSACTION : "to_wallet (transfer)"
    CATEGORY ||--o{ TRANSACTION : "categorizes"
    CATEGORY ||--o{ CATEGORY : "parent_category"
    CATEGORY ||--o{ BUDGET : "has"
    TRANSACTION }o--o{ TAG : "tagged_with"
    RECURRING_RULE ||--o{ TRANSACTION : "generates"
    SAVINGS_GOAL ||--o{ TRANSACTION : "funded_by"

    WALLET {
        UUID id PK
        String name
        String type "cash|bank|ewallet|credit|savings"
        String currencyCode "VND"
        Decimal initialBalance
        Decimal creditLimit "nullable"
        Int statementDay "nullable"
        Int dueDay "nullable"
        Bool includeInTotal
        String iconName
        String colorHex
        Int sortOrder
        Bool isArchived
    }

    CATEGORY {
        UUID id PK
        String name
        String type "expense|income"
        UUID parentId FK "nullable"
        String iconName
        String colorHex
        Int sortOrder
        Bool isSystem
        Bool isArchived
    }

    TRANSACTION {
        UUID id PK
        String type "expense|income|transfer"
        Decimal amount
        Decimal exchangeRate "default 1"
        Date date
        String note "nullable"
        UUID walletId FK
        UUID toWalletId FK "nullable"
        UUID categoryId FK "nullable"
        UUID recurringRuleId FK "nullable"
        UUID savingsGoalId FK "nullable"
        Data receiptImageData "externalStorage"
        Date createdAt
        Date updatedAt
    }

    TAG {
        UUID id PK
        String name
        String colorHex
    }

    BUDGET {
        UUID id PK
        UUID categoryId FK "nullable = total budget"
        Decimal limitAmount
        String period "monthly|weekly"
        Bool rolloverEnabled
        Int alertThresholdPercent "default 80"
        Date startDate
    }

    RECURRING_RULE {
        UUID id PK
        String title
        String type "expense|income|transfer"
        Decimal amount
        UUID walletId FK
        UUID categoryId FK
        String frequency "daily|weekly|monthly|yearly"
        Int interval "default 1"
        Date nextRunDate
        Bool autoCreate
        Int remindDaysBefore
        Bool isActive
    }

    SAVINGS_GOAL {
        UUID id PK
        String name
        Decimal targetAmount
        Decimal currentAmount
        Date targetDate "nullable"
        String iconName
        String colorHex
        Bool isCompleted
    }
```

### 6.3. Lưu ý kỹ thuật quan trọng
1. **Độ chính xác tiền tệ:** Tuyệt đối sử dụng kiểu `Decimal` (không dùng `Double`/`Float`) cho mọi trường số tiền và phép tính để tránh lỗi làm tròn dấu phẩy động.
2. **Lưu ảnh hóa đơn:** Sử dụng `@Attribute(.externalStorage)` trong SwiftData và nén ảnh (JPEG chất lượng ~0.6, resize tối đa 1600px) để không làm phình dung lượng database và đồng bộ iCloud nhanh hơn.
3. **Tính toán số dư:** Cache số dư hiện tại hoặc tính theo truy vấn tổng hợp (aggregate) theo tháng để danh sách 10.000+ giao dịch vẫn cuộn mượt 120fps.
4. **Chu kỳ tháng tùy chỉnh (Payday Cycle):** Nhiều người nhận lương ngày 5 hoặc ngày 10; toàn bộ bộ lọc tháng, ngân sách và báo cáo cần lấy mốc từ `cycleStartDay` do người dùng cấu hình.

---

## 7. Lộ Trình Phát Triển (Development Roadmap)

### Giai đoạn 1: MVP — Cốt lõi & Siêu mượt (4–6 tuần)
- [ ] Khởi tạo kiến trúc SwiftUI + SwiftData (Offline-first).
- [ ] Quản lý Ví (Tiền mặt, Ngân hàng, Ví điện tử) & Danh mục mặc định.
- [ ] Màn hình **Nhập giao dịch siêu tốc** (bàn phím máy tính, phím `000`, gợi ý danh mục).
- [ ] Màn hình Tổng quan & Sổ thu chi (nhóm theo ngày, vuốt xóa/nhân bản, tìm kiếm cơ bản).
- [ ] Báo cáo cơ bản (Biểu đồ Donut theo tháng + Tổng Thu/Chi).
- [ ] Bảo mật Face ID / Passcode & Dark Mode.

### Giai đoạn 2: Quản lý chủ động & Tiện ích iOS (3–4 tuần)
- [ ] Ngân sách tháng (Pace indicator + Thông báo 80%/100%) & Chu kỳ ngày nhận lương.
- [ ] Giao dịch định kỳ & Nhắc hóa đơn.
- [ ] Home Screen & Lock Screen Widgets (`WidgetKit`).
- [ ] Đồng bộ iCloud (`CloudKit`), Chế độ riêng tư (ẩn số dư), Xuất CSV/PDF.
- [ ] Chế độ xem Lịch (Calendar Heatmap) & Lọc nâng cao theo thẻ Tag.

### Giai đoạn 3: Thông minh & Mở rộng (4–6 tuần)
- [ ] Tích hợp `AppIntents`: Siri, Action Button, Control Center, mẫu Shortcut bắt giao dịch Apple Pay.
- [ ] Quét hóa đơn OCR bằng Apple Vision Framework.
- [ ] Mục tiêu tiết kiệm (Savings Goals) & Quản lý Thẻ tín dụng nâng cao (sao kê/đến hạn).
- [ ] Hỗ trợ đa tiền tệ & Theo dõi chi hộ / sổ nợ cơ bản.

---

## 8. Yêu Cầu Phi Chức Năng & Tiêu Chí Kiểm Thử (NFR & QA)

- **Hiệu năng:**
  - Thời gian khởi động lạnh (Cold Start) đến lúc bấm được nút `+`: **< 1.0 giây**.
  - Tốc độ khung hình ổn định **60/120 fps** khi cuộn danh sách giao dịch và tương tác biểu đồ.
- **Độ tin cậy dữ liệu:**
  - 100% Unit Test cho logic: cộng/trừ số dư ví, giao dịch chuyển khoản, điều chỉnh số dư, tính % ngân sách, chuyển kỳ tháng (kể cả tháng 28/29/30/31 ngày).
  - Xử lý xung đột đồng bộ iCloud an toàn (Last-write-wins theo `updatedAt`, không mất giao dịch).
- **Khả năng tiếp cận (Accessibility):**
  - Đạt chuẩn tương phản màu WCAG AA ở cả Light Mode và Dark Mode.
  - Đầy đủ nhãn `accessibilityLabel` cho VoiceOver và không vỡ layout khi bật cỡ chữ lớn (Dynamic Type).
