# ManageMoney — Ứng Dụng Quản Lý Chi Tiêu Cá Nhân (iOS — SwiftUI & SwiftData)

Mã nguồn iOS Native được xây dựng bám sát:
- Tài liệu thiết kế chức năng: [thiet-ke-app-quan-ly-chi-tieu-ios.md](./thiet-ke-app-quan-ly-chi-tieu-ios.md)
- Bộ quy chuẩn giao diện (UI Design System): [bo-rule-giao-dien-ios.md](./bo-rule-giao-dien-ios.md)

## Cấu trúc thư mục

```text
ManageMoney/
├── App/
│   ├── ManageMoneyApp.swift         # Khởi tạo SwiftData, Seed dữ liệu, Face ID & Privacy Blur
│   └── MainTabView.swift            # Tab Bar 4 tab + nút (+) trung tâm + Toast Hoàn tác
├── DesignSystem/
│   ├── Theme.swift                  # Color/Typography/Spacing/Radius/Motion/Haptic Tokens
│   ├── CurrencyFormatter.swift      # Định dạng VND/Ngoại tệ chuẩn Decimal & Privacy mask
│   ├── Components.swift             # AppCard, MoneyText, BudgetProgressBar, Buttons, EmptyState
│   └── TransactionRowView.swift     # Dòng giao dịch chuẩn 3 cột (§6.1)
├── Models/
│   ├── Enums.swift                  # WalletType, TransactionType, BudgetPeriod, AppAppearance
│   ├── Wallet.swift                 # @Model Wallet (Tiền mặt, Ngân hàng, Ví điện tử, Thẻ tín dụng)
│   ├── Category.swift               # @Model Category (2 cấp cha-con)
│   ├── Transaction.swift            # @Model Transaction & Tag (Decimal + externalStorage ảnh)
│   └── PlanningModels.swift         # @Model Budget, RecurringRule, SavingsGoal
├── Services/
│   ├── AppState.swift               # Trạng thái toàn cục, Privacy Mode, Payday Cycle, Undo Toast
│   ├── DataSeeder.swift             # Bộ ví & danh mục mặc định tối ưu cho người Việt
│   ├── FinanceCalculator.swift      # Tính toán số dư, ngân sách, Pace ratio, gợi ý danh mục
│   └── PlatformServices.swift       # Face ID, Apple Vision OCR hóa đơn, Xuất CSV, Local Notification
├── Features/
│   ├── QuickEntry/                  # Nhập giao dịch 3 giây + Máy tính tích hợp phím 000
│   ├── Dashboard/                   # Tổng quan, Ví ngang, Ngân sách tháng, Quản lý Ví
│   ├── Transactions/                # Sổ thu chi, Lịch Heatmap, Tìm kiếm & Lọc nâng cao
│   ├── Budgets/                     # Ngân sách, Giao dịch định kỳ, Mục tiêu tiết kiệm
│   ├── Analytics/                   # Biểu đồ Swift Charts Donut & Cột 6 tháng + Smart Insights
│   └── Settings/                    # Cài đặt, Quản lý Danh mục, Bảo mật, Xuất CSV
└── Extensions/
    ├── AppIntents.swift             # Siri, Shortcuts & Action Button
    └── ExpenseWidget.swift          # Mẫu WidgetKit Small/Medium
```

## Cách mở và chạy trên macOS (Xcode 15.4+ / iOS 17+)

1. Cài đặt [XcodeGen](https://github.com/yonaskolb/XcodeGen) (nếu chưa có):
   ```bash
   brew install xcodegen
   ```
2. Tại thư mục gốc chứa `project.yml`, tạo file `.xcodeproj`:
   ```bash
   xcodegen generate
   open ManageMoney.xcodeproj
   ```
3. Chọn thiết bị Simulator (vd: **iPhone 15 Pro — iOS 17+**) và nhấn **Cmd + R** để chạy ứng dụng, hoặc **Cmd + U** để chạy bộ Unit Tests (`FinanceCalculatorTests`).

> **Ghi chú:** Trên máy Windows không thể biên dịch Apple iOS SDK (`SwiftUI`/`SwiftData`/`UIKit`). Toàn bộ mã nguồn đã được viết theo đúng chuẩn Swift 5.9+ / iOS 17+ sẵn sàng build trực tiếp khi chuyển sang macOS + Xcode.
