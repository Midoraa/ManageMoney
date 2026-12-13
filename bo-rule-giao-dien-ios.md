# Bộ Rule Thiết Kế Giao Diện (UI Design System & Rules) — ManageMoney (iOS)

> **Phạm vi áp dụng:** Toàn bộ màn hình, thành phần giao diện (Components), Widgets và Sheets trong ứng dụng iOS.  
> **Tiêu chuẩn nền tảng:** Apple Human Interface Guidelines — **Apple Liquid Glass Style**, SwiftUI Native, hỗ trợ đầy đủ Light Mode, Dark Mode và Dynamic Type.

---

## 1. Nguyên Tắc Thiết Kế Cốt Lõi (Core UI Principles)

1. **Rõ ràng trước, thẩm mỹ sau (Clarity First):** Người dùng mở app tài chính để xem con số và nhập giao dịch, không phải để ngắm đồ họa phức tạp. Mọi thành phần không phục vụ cho việc đọc số hoặc thao tác đều phải lược bỏ.
2. **Thao tác một tay (Thumb-First Ergonomics):** Toàn bộ hành động tần suất cao (chuyển tab, bấm `+`, gõ số tiền, chọn danh mục, bấm Lưu) phải nằm ở **nửa dưới màn hình**.
3. **Màu sắc mang ngữ nghĩa (Semantic Only):** Không dùng màu đỏ/xanh lá để trang trí tùy tiện. Màu sắc phải phản ánh đúng bản chất dòng tiền (Thu / Chi / Cảnh báo / Chuyển khoản).
4. **Không nhảy giật bố cục (Zero Layout Shift):** Số tiền dùng chữ số đơn cách (`monospacedDigit`), ẩn số dư giữ nguyên chiều cao dòng, nút loading giữ nguyên kích thước nút.
5. **Nhất quán tuyệt đối (Strict Tokenization):** Không hard-code mã màu, kích thước chữ hay khoảng cách lẻ trong code; mọi giá trị phải gọi từ Design Tokens bên dưới.

---

## 2. Hệ Thống Màu Sắc (Color System & Tokens)

### 2.1. Bảng mã màu chuẩn (Light Mode & Dark Mode)

| Token | Vai trò | Light Mode | Dark Mode | Ghi chú sử dụng |
| :--- | :--- | :--- | :--- | :--- |
| `brand.primary` | Màu nhấn chính (CTA, Active Tab) | `#2563EB` | `#3B82F6` | Nút Lưu, nút `+`, tab đang chọn |
| `brand.primarySoft` | Nền nhấn nhạt | `#EFF6FF` | `#1E3A8A` (30%) | Nền chip đang chọn, badge nhẹ |
| `bg.canvas` | Nền màn hình chính | `#F2F2F7` | `#000000` | Tương đương `systemGroupedBackground` |
| `bg.surface` | Nền Card / List Item | `#FFFFFF` | `#1C1C1E` | Tương đương `secondarySystemGroupedBackground` |
| `bg.surfaceElevated` | Nền Sheet / Popover / Card nổi | `#FFFFFF` | `#2C2C2E` | Nâng bậc sáng trong Dark Mode thay vì đổ bóng |
| `text.primary` | Chữ chính, tiêu đề, số tiền | `#111827` | `#F9FAFB` | Độ tương phản ≥ 12:1 |
| `text.secondary` | Ghi chú, ngày giờ, tên ví | `#6B7280` | `#9CA3AF` | Độ tương phản ≥ 4.5:1 |
| `text.tertiary` | Placeholder, nhãn phụ | `#9CA3AF` | `#636366` | Không dùng cho thông tin quan trọng |
| `border.subtle` | Đường kẻ chia dòng / viền card | `#E5E7EB` | `#FFFFFF` (10%) | Độ dày `0.5pt` (hairline) |
| `semantic.income` | Thu nhập / An toàn ngân sách | `#16A34A` | `#22C55E` | Số tiền thu (`+`), tiến độ an toàn |
| `semantic.expense` | Chi tiêu / Vượt ngân sách / Xóa | `#DC2626` | `#EF4444` | Số tiền chi (`-`), cảnh báo vượt 100%, nút Xóa |
| `semantic.warning` | Cảnh báo sắp chạm ngưỡng (80–99%) | `#D97706` | `#F59E0B` | Thanh ngân sách cảnh báo, nhắc hóa đơn |
| `semantic.transfer` | Chuyển khoản nội bộ | `#0284C7` | `#38BDF8` | Giao dịch chuyển tiền giữa các ví |

### 2.2. Quy tắc sử dụng màu sắc (Color Rules)
- **Tỷ lệ 60 – 30 – 10:** 60% màu nền (`bg.canvas` / `bg.surface`), 30% màu chữ & trung tính, tối đa 10% màu nhấn (`brand` & `semantic`).
- **Tương phản tối thiểu (WCAG AA):**
  - Chữ thường (`< 18pt`): Tỷ lệ tương phản tối thiểu **4.5 : 1**.
  - Chữ lớn (`≥ 18pt` hoặc `14pt Bold`) và Icon: Tối thiểu **3.0 : 1**.
- **Quy tắc Icon danh mục & ví (Adaptive Light / Dark):**
  - **Light Mode:** Giữ container hình tròn kính mờ (`ultraThinMaterial` + nền màu danh mục độ mờ `14%` + viền sáng khúc xạ nhẹ) cùng SF Symbol màu danh mục (`.hierarchical`), kèm vòng chọn xanh dương khi được chọn.
  - **Dark Mode:** Bỏ container, hiển thị SF Symbol đơn sắc không nền thích ứng tự động (`AppColors.textPrimary` ở trạng thái thường, `AppColors.brandPrimary` khi được chọn) với `.symbolRenderingMode(.monochrome)`.
- **Dark Mode:** Không bao giờ dùng nền `#FFFFFF` thuần hoặc đổ bóng đen trong Dark Mode. Sử dụng phân cấp nền (`#000000` → `#1C1C1E` → `#2C2C2E`) để tạo chiều sâu.

---

## 3. Hệ Thống Chữ Viết & Định Dạng Số Tiền (Typography & Numbers)

### 3.1. Bảng phân cấp chữ (Type Scale)
Sử dụng font hệ thống **SF Pro** cho văn bản và **SF Pro Rounded** cho con số lớn (số dư tổng, màn hình nhập tiền).

| Token | Font & Weight | Size (pt) | Line Height | SwiftUI Style | Ứng dụng |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `type.heroAmount` | SF Pro Rounded · Bold | `34` | `40` | `.largeTitle` | Số tiền đang gõ ở Quick Entry, Số dư tổng |
| `type.screenTitle` | SF Pro · Bold | `28` | `34` | `.title` | Tiêu đề lớn của Tab (Large Navigation Title) |
| `type.cardAmount` | SF Pro Rounded · Semibold | `22` | `28` | `.title2` | Tổng thu/chi trong Card báo cáo, số dư ví chính |
| `type.sectionTitle` | SF Pro · Semibold | `17` | `22` | `.headline` | Tiêu đề mục (Ví của tôi, Ngân sách tháng...) |
| `type.body` | SF Pro · Regular | `16` | `22` | `.body` | Tên danh mục, nội dung chính, dòng cài đặt |
| `type.bodyBold` | SF Pro · Semibold | `16` | `22` | `.callout` | Số tiền trên dòng giao dịch, tên nút CTA |
| `type.subhead` | SF Pro · Regular | `14` | `19` | `.subheadline` | Ghi chú giao dịch, tên ví phụ, ngày tháng |
| `type.caption` | SF Pro · Medium | `12` | `16` | `.caption` | Nhãn phụ, % ngân sách, thẻ tag `#chip` |
| `type.micro` | SF Pro · Medium | `10` | `12` | `.caption2` | Nhãn Tab Bar, số nhỏ trong ô Lịch (Calendar) |

### 3.2. Bộ Rule Định Dạng Tiền Tệ & Số (Bắt buộc tuân thủ)
1. **Chữ số đơn cách (Tabular Figures):** Mọi số tiền, ngày tháng, phần trăm **bắt buộc** gắn `.monospacedDigit()` để các hàng chữ số thẳng cột tuyệt đối khi nhìn dọc danh sách.
2. **Định dạng VND chuẩn Việt Nam:**
   - Dùng dấu chấm `.` phân cách hàng nghìn: `1.250.000 ₫` (dùng non-breaking space `\u{00A0}` trước `₫` để không bao giờ bị rớt dòng riêng chữ `₫`).
   - Không hiển thị phần thập phân `,00` với tiền VND. Với ngoại tệ (USD, EUR) hiển thị tối đa 2 chữ số thập phân (`$12.50`).
3. **Quy tắc dấu & màu số tiền:**
   - **Chi tiêu:** Luôn có dấu `-` (vd: `-45.000 ₫`). Trong danh sách dùng `text.primary` để đỡ rối mắt (hoặc `semantic.expense` ở khu vực tổng hợp/cảnh báo).
   - **Thu nhập:** Luôn có dấu `+` và dùng màu `semantic.income` (vd: `+18.000.000 ₫`).
   - **Chuyển khoản:** Không dùng dấu `+`/`-` (dùng biểu tượng `⇄` màu `semantic.transfer`).
4. **Chống cắt số tiền (No Truncation Rule):**
   - **Cấm tuyệt đối** để số tiền bị cắt thành `12.500...`.
   - Mọi nhãn hiển thị số tiền phải đặt `lineLimit(1)` + `.minimumScaleFactor(0.7)`.
   - Trên không gian hẹp (Widget nhỏ, ô Lịch, thẻ Ví ngang): rút gọn theo quy chuẩn nhất quán: `< 1.000.000` → `450k` hoặc `450.000`; `≥ 1.000.000` → `12,4 Tr`; `≥ 1.000.000.000` → `1,25 Tỷ`.

---

## 4. Lưới, Khoảng Cách, Bo Góc & Độ Sâu (Layout & Spacing)

### 4.1. Hệ thống khoảng cách (4pt / 8pt Grid)
Mọi padding, margin và gap phải là bội số của `4pt` (trừ đường viền `0.5pt` hoặc `1pt`):

| Token | Giá trị | Mục đích sử dụng |
| :--- | :--- | :--- |
| `space.2xs` | `4 pt` | Khoảng cách giữa tiêu đề và phụ đề trên cùng 1 dòng |
| `space.xs` | `8 pt` | Khoảng cách giữa các phím số, chip tag, icon và chữ gần nhau |
| `space.sm` | `12 pt` | Khoảng cách giữa icon danh mục và cột chữ trong Transaction Row |
| `space.md` | `16 pt` | **Chuẩn mặc định:** Lề trái/phải màn hình, padding trong Card, khoảng cách giữa các Card |
| `space.lg` | `20 pt` | Khoảng cách giữa các Section lớn |
| `space.xl` | `24 pt` | Khoảng cách tách biệt nhóm nội dung chính, padding đỉnh Modal Sheet |
| `space.2xl` | `32 pt` | Khoảng trống lớn cho Empty State |

### 4.2. Quy tắc Bo góc (Corner Radius) — Chuẩn Concentric
Áp dụng công thức đồng tâm: `innerRadius = max(outerRadius - padding, 6pt)` và dùng `.continuous` (squircle chuẩn Apple).

| Thành phần | Corner Radius (Apple iOS 26 Concentric) |
| :--- | :--- |
| Bottom Sheet (gốc Apple) | Tự động đồng tâm theo thiết bị (không ghi đè `.presentationCornerRadius`) |
| Card chính (Tổng quan, Ngân sách, Báo cáo) | `26 pt` (`.continuous`) |
| Thẻ Ví mini, Ô tóm tắt | `20 pt` (`.continuous`) |
| Phím trên bàn phím số (Numpad Key) | `16 pt` (`.continuous`) |
| Ô ngày trên Lịch Heatmap | `12 pt` (`.continuous`) |
| Nút bấm chính / phụ (CTA), Tag Chip, Progress Bar | `999 pt` (`Capsule`) |

### 4.3. Chất liệu Liquid Glass, Viền khúc xạ & Độ sâu (Liquid Glass & Elevation)
- **Nền môi trường (Ambient Liquid Backdrop):** Mọi màn hình chính dùng nền `LiquidBackdropView` với các vùng sáng tỏa tròn siêu dịu (xanh dương, xanh ngọc, tím nhạt) ở độ mờ thấp (`8%–24%`, blur `40pt`) để lớp kính phía trên thể hiện rõ độ trong suốt và chiều sâu.
- **Bề mặt kính Liquid Glass (`liquidGlass` / `liquidGlassCapsule`):**
  - Trên **iOS 26+**, sử dụng API gốc **`.glassEffect(.regular, in: shape)`** (và `.glassEffect(.regular.tint(...), in: shape)` khi có màu nhấn) để có hiệu ứng khúc xạ phần cứng chuẩn Apple. Trên iOS 17–18 tự động fallback sang `.ultraThinMaterial` + viền khúc xạ `glassRimGradient`.
  - **Bottom Sheet gốc Apple:** Không ghi đè `.presentationBackground` hay `.presentationCornerRadius` và không đặt nền đục đè lên nội dung Sheet; dùng `.presentationDetents` + `.presentationDragIndicator(.visible)` + `.presentationContentInteraction(.scrolls)` để thừa hưởng trọn vẹn chất liệu Liquid Glass và bo góc đồng tâm của iOS.
- **Thanh điều hướng (Native Apple `TabView`):**
  - Sử dụng `TabView` gốc của Apple để iOS 26 tự động render Floating Liquid Glass Tab Bar và tách biệt hoàn toàn với `.searchable` mà không đè nội dung.

### 4.4. Quy Tắc Thích Ứng Màn Hình Gập (Foldable & Multi-Window Adaptive Layout)
- **Ngưỡng chuyển bố cục (`AdaptiveBreakpoint.expandedWidth = 600 pt` hoặc `horizontalSizeClass == .regular`):**
  - **Chế độ gập (`< 600 pt` / Compact):** Bố cục 1 cột dọc, lề ngang `16 pt`, bàn phím số Quick Entry ghim sticky cạnh dưới.
  - **Chế độ mở gập (`≥ 600 pt` / Regular):** Bố cục **2 cột / chia 2 nửa trái–phải** (lề ngang `24 pt`, chiều rộng tối đa dễ đọc `1040 pt` căn giữa) để **tránh đặt nút bấm hoặc thẻ nội dung chính nằm vắt ngang nếp gấp giữa màn hình**:
    - *Tổng quan:* Cột trái (Số dư + Ví + Ngân sách) · Cột phải (Giao dịch gần đây tới 10 dòng).
    - *Sổ thu chi:* Nửa trái cố định (Bộ chọn tháng + Tóm tắt + Lịch Heatmap) · Nửa phải (Danh sách giao dịch cuộn độc lập).
    - *Kế hoạch tài chính:* Lưới 2 cột (`LazyVGrid`).
    - *Báo cáo:* Biểu đồ Donut và Biểu đồ cột đặt song song 2 cột.
    - *Nhập giao dịch (Quick Entry):* Nửa trái (Số tiền, Danh mục, Ghi chú/Tag/OCR) · Nửa phải (Bàn phím số + nút `LƯU GIAO DỊCH` thuận ngón cái tay phải).

---

## 5. Quy Tắc Công Thái Học & Vùng Chạm (Touch Targets & Ergonomics)

1. **Vùng chạm tối thiểu:** Mọi nút bấm, icon, dòng chọn phải có vùng chạm tối thiểu **`44 × 44 pt`** (kể cả khi icon hiển thị chỉ `20pt`, cần mở rộng `.contentShape(Rectangle())`).
2. **Chiều cao thành phần chuẩn:**
   - Nút CTA chính (Lưu, Tiếp tục): **`52 pt`**.
   - Dòng giao dịch (Transaction Row): **`62 – 66 pt`**.
   - Dòng cài đặt (Settings Row): **`48 – 52 pt`**.
   - Hàng phím số Quick Entry: **`52 – 56 pt`**.
3. **Phân vùng màn hình (Thumb Zone Rule):**
   - **Vùng xanh (Dưới cùng 40%):** Tab Bar, Nút `+`, Bàn phím số, Nút `Lưu`, Bộ lọc nhanh.
   - **Vùng vàng (Giữa 40%):** Danh sách giao dịch, Biểu đồ, Thẻ ngân sách, Lưới chọn danh mục.
   - **Vùng đỏ (Trên cùng 20%):** Tiêu đề màn hình, Bộ chọn tháng, Nút Cài đặt, Nút Đóng (`✕`) — *luôn hỗ trợ kéo xuống (swipe down) để đóng Sheet mà không cần với lên nút `✕`*.

---

## 6. Bộ Rule Cho Từng Thành Phần (Component Rules)

### 6.1. Dòng Giao Dịch (Transaction Row)
- **Cấu trúc cố định 3 cột:** `[Icon 40pt]` — `[Nội dung: 2 dòng tối đa]` — `[Số tiền căn phải]`.
- **Quy tắc hiển thị nội dung (Tránh trùng lặp & Trống rỗng):**
  - *Có ghi chú:* Dòng 1 = **Ghi chú** (`body`, Bold/Medium) · Dòng 2 = Tên danh mục · Tên ví (`subhead`, `text.secondary`).
  - *Không có ghi chú:* Dòng 1 = **Tên danh mục** (`body`, Medium) · Dòng 2 = Tên ví · Giờ (`subhead`, `text.secondary`).
- **Quy tắc đường kẻ (Divider):** Thụt lề trái `68pt` (bắt đầu từ cột chữ, không kẻ xuyên qua vòng tròn icon); dòng cuối cùng trong Card **không có đường kẻ dưới**.
- **Cử chỉ:**
  - Vuốt trái: `Nhân bản` (Xanh dương) + `Xóa` (Đỏ).
  - Vuốt phải: `Sửa` (Cam/Xanh).

### 6.2. Thẻ Thông Tin (Cards)
- Mỗi Card tối đa **3 tầng thông tin** (Tiêu đề nhỏ → Con số chính → Dòng ngữ cảnh/tiến độ).
- Padding trong Card cố định **`16 pt`**.
- Không đặt quá **2 màu semantic** nổi bật trong cùng một Card (ngoại trừ biểu đồ đa danh mục).

### 6.3. Nút Bấm (Buttons) & Trạng Thái
- **4 cấp độ nút:**
  1. *Primary:* Nền `brand.primary`, chữ trắng, bo `14pt`, cao `52pt` (mỗi màn hình/sheet chỉ có **tối đa 1 nút Primary**).
  2. *Secondary:* Nền `brand.primarySoft`, chữ `brand.primary`, bo `12pt`.
  3. *Ghost / Text:* Không nền, chữ `brand.primary` hoặc `text.secondary`.
  4. *Destructive:* Nền đỏ nhạt (`semantic.expense` 12%) + chữ `semantic.expense` (hoặc nền đỏ đậm chỉ trong bước xác nhận xóa dữ liệu vĩnh viễn).
- **Trạng thái tương tác:**
  - *Pressed:* Co nhẹ `scaleEffect(0.97)` + `opacity(0.85)` trong `0.12s`.
  - *Disabled:* `opacity(0.4)`, không phản hồi chạm.
  - *Loading:* Thay chữ bằng `ProgressView` nhưng giữ nguyên chiều rộng & chiều cao nút.

### 6.4. Thanh Tiến Độ Ngân Sách (Budget Progress Bar)
- Chiều cao thanh: **`8 pt`** (trong danh sách) hoặc **`10 pt`** (ở thẻ tổng quan), bo tròn `999pt`.
- **Quy tắc đổi màu tự động:**
  - `0% – 79%`: `semantic.income` (hoặc `brand.primary`).
  - `80% – 99%`: `semantic.warning` (Cam vàng).
  - `≥ 100%`: `semantic.expense` (Đỏ) + nhãn phụ ghi rõ số tiền vượt (vd: `Vượt 250.000 ₫`).
- **Vạch nhịp độ (Pace Marker):** Vạch dọc rộng `2pt`, cao hơn thanh progress `4pt`, màu `text.primary` (opacity 70%) đánh dấu tỷ lệ ngày đã trôi qua trong tháng.

### 6.5. Bàn Phím Số Tích Hợp (Quick Entry Numpad)
- **Ghim cố định đáy màn hình (Sticky Bottom Inset):** Toàn bộ cụm bàn phím số + nút `Lưu giao dịch` **bắt buộc ghim cố định** ở đáy màn hình bằng `.safeAreaInset(edge: .bottom, spacing: 0)` kèm đường kẻ `0.5pt` ở cạnh trên. Phần nội dung phía trên (số tiền, danh mục, ghi chú, thông báo lỗi) nằm trong `ScrollView` độc lập để bàn phím và nút `Lưu` **không bao giờ dịch chuyển** khi nội dung thay đổi.
- **Khoảng cách đáy đồng nhất:** Nút `Lưu giao dịch` cách cạnh trên Safe Area (Home Indicator) cố định **`8 pt`** (`.padding(.bottom, AppSpacing.sm)`), nền bàn phím kéo tràn xuống hết vùng Safe Area đáy (`ignoresSafeArea(edges: .bottom)`).
- Bố cục cố định 4 cột × 5 hàng (có hàng nút `Lưu` ở dưới cùng).
- Nền bàn phím tách nhẹ với phần nội dung phía trên (`bg.surfaceElevated`).
- Khi người dùng đang gõ phép tính (vd: `45.000 + 20.000`), nút `Lưu` tự động đổi nhãn thành `=` để tính kết quả trước; khi đã là số hoàn chỉnh, nút hiển thị `✓ Lưu`.

### 6.6. Thông Báo, Toast & Xác Nhận (Feedback & Modals)
- **Không lạm dụng Alert Popup:**
  - Xóa 1 giao dịch đơn lẻ → Xóa ngay lập tức + hiện **Toast ở phía trên Tab Bar** trong **5 giây** với nút **`Hoàn tác`**.
  - Chỉ dùng **Confirmation Dialog / Alert** cho hành động không thể hoàn tác diện rộng (Xóa cả Ví có dữ liệu, Reset toàn bộ dữ liệu).
- **Sheet (Bottom Sheet):**
  - **Mặc định 1/2 màn hình (`.medium`) cho nội dung gọn/vừa:** Mọi Bottom Sheet có nội dung không quá dài (Tạo Ngân sách, Tạo Mục tiêu, Tạo Lịch định kỳ, Thêm/Quản lý Ví, Chọn ngày, Gắn thẻ, Lọc nâng cao, Thêm danh mục) **bắt buộc đặt mặc định ở 1/2 màn hình** (`.presentationDetents([.medium, .large])`) kèm thanh kéo (Grabber) ở đỉnh để tối ưu thao tác 1 tay, cho phép kéo mở rộng lên toàn màn hình khi cần hoặc vuốt xuống để đóng.
  - **Toàn màn hình (`.large`) cho nội dung dày:** Chỉ dùng cho màn hình có nhiều nhóm nội dung hoặc bàn phím số cố định (Quick Entry, Cài đặt, Quản lý danh sách danh mục).
  - Nếu người dùng đã nhập số tiền ở Quick Entry mà vuốt đóng, giữ trạng thái nháp hoặc hỏi nhẹ để tránh mất dữ liệu.

---

## 7. Quy Tắc Icon & Hình Ảnh (Iconography)

- **Thư viện chuẩn:** 100% UI hệ thống dùng **SF Symbols** (độ dày `.medium` hoặc `.semibold`, không trộn lẫn nét mảnh `.ultraLight` với `.heavy`).
- **Kích thước chuẩn:**
  - Tab Bar: `22 pt`
  - Navigation Bar: `20 pt`
  - Icon danh mục: `20 pt` nằm trong vòng tròn `40 × 40 pt` (trong Quick Entry lưới chọn: icon `22 pt` trong vòng tròn `48 × 48 pt`)
  - Icon phụ cạnh chữ (ngày, ví, tag): `14 – 16 pt`
- **Ảnh hóa đơn đính kèm:** Hiển thị dạng thumbnail vuông `48 × 48 pt`, bo góc `10 pt`, chạm vào mở xem toàn màn hình hỗ trợ pinch-to-zoom.

---

## 8. Quy Tắc Chuyển Động & Rung Phản Hồi (Motion & Haptics)

### 8.1. Chuyển động (Animation)
- **Nguyên tắc:** Nhanh, dứt khoát, không cản trở thao tác kế tiếp.
- **Thông số chuẩn SwiftUI:**
  - Phản hồi nút/chọn chip: `.spring(response: 0.25, dampingFraction: 0.85)`
  - Mở/đóng Sheet, chuyển tab nội dung: `.spring(response: 0.35, dampingFraction: 0.82)`
  - Đổi con số (số dư, tổng chi): `.contentTransition(.numericText())` để số cuộn mượt khi thay đổi.
- **Tôn trọng người dùng:** Luôn kiểm tra `@Environment(\.accessibilityReduceMotion)` để thay animation trượt/phóng bằng `fade` đơn giản khi người dùng bật Giảm chuyển động.

### 8.2. Phản hồi xúc giác (Haptic Feedback)

| Thao tác | Loại Haptic (iOS) |
| :--- | :--- |
| Bấm phím trên bàn phím số | `UIImpactFeedbackGenerator(style: .light)` |
| Chọn danh mục / Chuyển Segmented / Chuyển tháng | `UISelectionFeedbackGenerator().selectionChanged()` |
| Bấm nút `+` mở Quick Entry | `UIImpactFeedbackGenerator(style: .medium)` |
| Lưu giao dịch thành công | `UINotificationFeedbackGenerator().notificationOccurred(.success)` |
| Ngân sách chạm 80% hoặc vượt 100% | `UINotificationFeedbackGenerator().notificationOccurred(.warning)` |
| Lỗi nhập liệu (số tiền = 0, chưa chọn ví) | `UINotificationFeedbackGenerator().notificationOccurred(.error)` |

---

## 9. Quy Tắc Các Trạng Thái Đặc Biệt (Edge States)

1. **Empty State (Chưa có dữ liệu):**
   - Bố cục căn giữa: 1 Icon SF Symbol (`48pt`, màu `text.tertiary`) + 1 Tiêu đề ngắn (tối đa 1 dòng) + 1 Câu mô tả ngắn (tối đa 2 dòng) + 1 Nút CTA rõ ràng (vd: *"Ghi khoản chi đầu tiên"*).
2. **Loading State:**
   - Dùng **Skeleton Shimmer** khớp chính xác hình dạng Card/Row thật. Không dùng vòng xoay trống giữa màn hình.
3. **Error State (Lỗi nhập liệu):**
   - Lắc nhẹ trường bị lỗi (shake animation `±6pt` trong `0.25s`) + haptic `.error` + hiển thị dòng chữ đỏ ngắn ngay dưới trường đó (vd: *"Vui lòng nhập số tiền lớn hơn 0"*).
4. **Privacy Mode (Ẩn số dư):**
   - Thay toàn bộ con số tiền bằng `••••••` cùng font/size để **không làm xô lệch bố cục**; giữ nguyên dấu hoặc màu nhẹ nếu cần phân biệt thu/chi.

---

## 10. Checklist Kiểm Duyệt Giao Diện (UI QA Checklist)

Trước khi hoàn thành bất kỳ màn hình nào, bắt buộc kiểm tra đủ 10 điểm sau:

- [ ] **Thao tác 1 tay:** Nút chính có nằm trong vùng ngón cái (nửa dưới màn hình) không?
- [ ] **Vùng chạm:** Mọi nút/icon có đạt tối thiểu `44 × 44 pt` không?
- [ ] **Số tiền:** Đã bật `.monospacedDigit()`, chuẩn dấu chấm VND, và không bị cắt `...` khi số lên tới `999.999.999 ₫` chưa?
- [ ] **Dark Mode:** Đã kiểm tra độ tương phản, không còn bóng đen thừa hay nền trắng gắt chưa?
- [ ] **Dynamic Type:** Tăng cỡ chữ iOS lên mức lớn (AX1–AX2) có bị vỡ layout hay chồng chữ không?
- [ ] **Khoảng cách:** Tất cả padding/margin có tuân thủ lưới `4pt/8pt` và lề màn hình `16pt` không?
- [ ] **Ngữ nghĩa màu:** Thu (`+` xanh lá), Chi (`-` đỏ/chính), Chuyển khoản (xanh dương), Cảnh báo (cam) đã nhất quán chưa?
- [ ] **Trạng thái biên:** Đã có đủ Empty State, Privacy Mode (`••••••`), và xử lý khi ghi chú quá dài (tối đa 1–2 dòng) chưa?
- [ ] **Haptic & Motion:** Đã gắn đúng mức rung và tôn trọng `Reduce Motion` chưa?
- [ ] **Safe Area:** Hiển thị chuẩn trên cả iPhone màn hình nhỏ (iPhone SE/Mini) và iPhone có Dynamic Island (Pro Max) chưa?
