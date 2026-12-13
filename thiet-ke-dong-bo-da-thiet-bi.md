# Thiết Kế Đồng Bộ Đa Thiết Bị iPhone & iPad (iOS / iPadOS · iCloud) — ManageMoney

> **Mục tiêu:** Sử dụng **ManageMoney** trên nhiều thiết bị **iPhone và iPad** (bao gồm iPhone gập) cùng Apple ID với **dữ liệu tài chính đồng nhất 100%**, hoạt động mượt khi ngoại tuyến (*offline-first*), không trùng lặp ví/danh mục, bảo mật hoàn toàn trong tài khoản iCloud cá nhân và không tốn chi phí server.

---

## 1. Kiến Trúc Đồng Bộ Thuần Apple (iOS & iPadOS)

Sử dụng 100% công nghệ gốc của Apple trên iPhone & iPad (`TARGETED_DEVICE_FAMILY: "1,2"` đã cấu hình sẵn trong `project.yml`):
- **SwiftData + CloudKit Private Database:** Đồng bộ 2 chiều toàn bộ dữ liệu tài chính (Ví, Danh mục, Giao dịch, Thẻ, Ngân sách, Định kỳ, Mục tiêu, Ảnh hóa đơn).
- **`NSUbiquitousKeyValueStore` (iCloud Key-Value):** Đồng bộ tức thì các tùy chọn cài đặt dùng chung giữa iPhone và iPad.
- **App Groups (`group.com.hope.managemoney`):** Chia sẻ chung dữ liệu SwiftData giữa App chính, Widget màn hình chính và Phím tắt (App Intents) trên cùng thiết bị.
- **Silent Push (`remote-notification`):** Tự động đánh thức và kéo thay đổi về nền ngay khi iPhone hoặc iPad khác vừa thêm/sửa/xóa giao dịch.

```mermaid
flowchart LR
    subgraph D1["iPhone (iOS)"]
        UI1["SwiftUI Views / Widget"] --> SD1["SwiftData Local Store\n(App Group)"]
        AS1["AppState"] --> KVS1["NSUbiquitousKeyValueStore"]
    end

    subgraph Cloud["Apple iCloud (Private Database)"]
        CK["CloudKit Container\niCloud.com.hope.managemoney"]
        IKVS["iCloud Key-Value Store"]
        APNS["APNs Silent Push\n(remote-notification)"]
    end

    subgraph D2["iPad / iPhone khác (iPadOS / iOS)"]
        UI2["SwiftUI Adaptive Views / Widget"] --> SD2["SwiftData Local Store\n(App Group)"]
        AS2["AppState"] --> KVS2["NSUbiquitousKeyValueStore"]
    end

    SD1 <-->|"Đồng bộ Delta\n+ CKAsset"| CK
    SD2 <-->|"Đồng bộ Delta\n+ CKAsset"| CK
    CK -.->|"Đẩy cập nhật nền"| APNS
    APNS -.-> SD1
    APNS -.-> SD2
    KVS1 <--> IKVS
    KVS2 <--> IKVS
```

### Phân loại dữ liệu đồng bộ iCloud vs dữ liệu cục bộ theo máy

| Nhóm dữ liệu | Cơ chế lưu & đồng bộ | Lý do |
| :--- | :--- | :--- |
| `Wallet`, `Category`, `Transaction`, `Tag`, `Budget`, `RecurringRule`, `SavingsGoal` | **SwiftData + CloudKit Private DB** | Dữ liệu cốt lõi, cần đồng nhất tuyệt đối giữa mọi máy iPhone & iPad |
| Ảnh hóa đơn (`Transaction.receiptImageData`) | `@Attribute(.externalStorage)` → **`CKAsset`** | Nén JPEG (`0.7`, max `1600px`) trước khi lưu để đồng bộ nhanh và tiết kiệm dung lượng iCloud |
| `cycleStartDay`, `defaultCurrencyCode`, `autoSaveOnCategoryTap`, `language`, `appearance` | **`NSUbiquitousKeyValueStore`** | Cài đặt tài chính & hiển thị chung, đồng bộ tức thì |
| `isBiometricLockEnabled`, `isPrivacyMode`, `hapticsEnabled` | **`UserDefaults.standard`** *(Cục bộ)* | Khóa Face ID / Touch ID (iPad), ẩn số dư tạm thời và rung phản hồi (iPhone) nên giữ riêng theo từng thiết bị |

---

## 2. Điều Chỉnh Bắt Buộc Trên SwiftData Models Cho CloudKit

CloudKit áp đặt **4 quy tắc nghiêm ngặt** lên schema của SwiftData. Cần hoàn thiện trước khi kích hoạt đồng bộ iCloud:

### 2.1. Checklist đối chiếu với mã nguồn ManageMoney hiện tại

| Quy tắc CloudKit | Trạng thái hiện tại | Hành động đã hoàn thiện |
| :--- | :--- | :--- |
| **1. Không dùng `@Attribute(.unique)`** | Đạt | Giữ nguyên trên cả 7 `@Model` |
| **2. Mọi `@Relationship` phải là Optional** | Đạt | Giữ nguyên trên cả 7 `@Model` |
| **3. Mọi thuộc tính non-optional PHẢI có giá trị mặc định khai báo trực tiếp** | **Đã đạt** | Đã bổ sung giá trị mặc định cho toàn bộ 7 `@Model` |
| **4. Khai báo đầy đủ quan hệ ngược (`inverse`) 2 chiều** | **Đã đạt** | Đã bổ sung `budgets` & `recurringRules` trên `Category`, `recurringRules` trên `Wallet` |

### 2.2. Mẫu chuẩn hóa Model (`Wallet.swift`)

```swift
@Model
final class Wallet {
    var id: UUID = UUID()
    var name: String = ""
    var typeRaw: String = WalletType.cash.rawValue
    var currencyCode: String = "VND"
    var initialBalance: Decimal = 0
    var creditLimit: Decimal?
    var statementDay: Int?
    var dueDay: Int?
    var includeInTotal: Bool = true
    var iconName: String = "banknote.fill"
    var colorHex: String = "#2563EB"
    var sortOrder: Int = 0
    var isArchived: Bool = false

    @Relationship(deleteRule: .nullify, inverse: \Transaction.wallet)
    var outgoingTransactions: [Transaction]?

    @Relationship(deleteRule: .nullify, inverse: \Transaction.toWallet)
    var incomingTransfers: [Transaction]?

    @Relationship(deleteRule: .nullify, inverse: \RecurringRule.wallet)
    var recurringRules: [RecurringRule]?
    // ...
}
```

> **Quy tắc tiến hóa Schema trên CloudKit:**
> - Sau khi đã Deploy Schema lên Production, chỉ được **thêm thuộc tính mới** (optional hoặc có giá trị mặc định), không xóa cứng hay đổi kiểu trường cũ.
> - Kết hợp `VersionedSchema` và `SchemaMigrationPlan` của SwiftData cho các bản cập nhật sau này.

---

## 3. Cấu Hình `ModelContainer` (CloudKit + App Group)

Cập nhật `ManageMoneyApp.swift` để bật đồng bộ iCloud Private Database, đồng thời fallback an toàn về local store nếu thiết bị chưa đăng nhập iCloud hoặc tắt iCloud Drive:

```swift
let sharedModelContainer: ModelContainer = {
    let schema = Schema([
        Wallet.self,
        Category.self,
        Transaction.self,
        Tag.self,
        Budget.self,
        RecurringRule.self,
        SavingsGoal.self
    ])

    let config = ModelConfiguration(
        "ManageMoney",
        schema: schema,
        isStoredInMemoryOnly: false,
        groupContainer: .identifier("group.com.hope.managemoney"),
        cloudKitDatabase: .private("iCloud.com.hope.managemoney")
    )

    do {
        return try ModelContainer(for: schema, configurations: [config])
    } catch {
        // Fallback cục bộ khi chạy Simulator chưa cấu hình CloudKit hoặc người dùng tắt iCloud
        let localConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        return try! ModelContainer(for: schema, configurations: [localConfig])
    }
}()
```

---

## 4. Chống Trùng Lặp Dữ Liệu Khởi Tạo (`DataSeeder`) & Xử Lý Xung Đột

Khi cài ManageMoney lên chiếc iPhone thứ 2, app có thể mở trước khi iCloud kịp kéo dữ liệu về, dẫn đến việc chạy lại `DataSeeder` và **nhân đôi Ví / Danh mục mặc định**.

### Cơ chế 3 lớp chống trùng lặp tuyệt đối
1. **Cờ đồng bộ `NSUbiquitousKeyValueStore`:**
   - Khi iPhone đầu tiên seed xong dữ liệu mẫu, lưu `NSUbiquitousKeyValueStore.default.set(true, forKey: "hasSeededDefaults_v1")`.
   - iPhone thứ 2 kiểm tra cả SwiftData cục bộ lẫn cờ iCloud Key-Value trước khi quyết định seed.
2. **UUID cố định (Deterministic UUID) cho dữ liệu mặc định:**
   - Gán `UUID` cố định cho từng ví và danh mục hệ thống (`Tiền mặt`, `Ngân hàng`, `Ăn uống`, `Di chuyển`...).
3. **Bộ gộp trùng tự động (`DataDeduplicator`):**
   - Lắng nghe `NSPersistentStoreRemoteChange` mỗi khi CloudKit vừa tải bản ghi mới từ iPhone khác.
   - Nếu phát hiện trùng `Wallet` hoặc `Category` hệ thống (cùng `id` hoặc cùng `isSystem == true && name && typeRaw`), tự động chuyển toàn bộ liên kết `Transaction`, `Budget`, `RecurringRule` về bản ghi gốc rồi xóa bản ghi thừa.

### Quy tắc xử lý xung đột (Conflict Resolution) khi 1 máy Offline & 1 máy Online

Khi iPhone A tắt mạng và thay đổi dữ liệu, đồng thời iPhone B vẫn đang sử dụng online, lúc iPhone A bật mạng trở lại **SwiftData + CloudKit** sẽ tự đồng bộ theo 5 kịch bản chi tiết sau:

| # | Kịch bản xung đột | Hành vi mặc định của CloudKit | Giải pháp chuẩn hóa trên ManageMoney |
| :--- | :--- | :--- | :--- |
| **1** | **Cả 2 máy đều THÊM giao dịch mới** *(95% trường hợp)* | Không xung đột — mỗi `Transaction` có `id: UUID` riêng nên tự gộp đủ cả 2 bên | Số dư ví (`Wallet`) được `FinanceCalculator` tính động (`initialBalance + Σ thu - Σ chi`), **không lưu số cộng dồn**, nên số dư luôn khớp 100%.<br>**Cần refactor `SavingsGoal`:** Chuyển `currentAmount` từ biến cộng dồn trực tiếp sang **tính động từ tổng `contributions: [Transaction]?`** để 2 máy cùng nạp tiền lúc offline không bị ghi đè mất 1 khoản nạp. |
| **2** | **Cả 2 máy cùng SỬA đúng 1 bản ghi** *(giao dịch / ví / ngân sách)* | - Sửa **2 trường khác nhau** (vd: máy A sửa `note`, máy B sửa `category`) → gộp theo từng thuộc tính (*property-level merge*), giữ đủ cả 2.<br>- Sửa **cùng 1 trường** (vd: cùng sửa `amount`) → **Last-Write-Wins (LWW)** theo mốc thời gian cập nhật sau cùng. | Luôn cập nhật `tx.updatedAt = .now` mỗi lần lưu chỉnh sửa để thứ tự LWW chính xác tuyệt đối. |
| **3** | **Máy A SỬA, Máy B đã XÓA cùng 1 giao dịch** | Nếu xóa cứng (`modelContext.delete`), thao tác **Xóa luôn thắng Sửa** → giao dịch biến mất trên cả 2 máy. | Áp dụng **Soft Delete**: bổ sung trường `deletedAt: Date? = nil` trên `Transaction` (ẩn khỏi danh sách và giữ trong "Đã xóa gần đây" 30 ngày trước khi dọn sạch). Nhờ đó thao tác xóa chỉ là cập nhật thuộc tính, người dùng luôn khôi phục được nếu lỡ xóa nhầm trên máy kia. |
| **4** | **Máy A tạo giao dịch vào Ví/Danh mục mà Máy B vừa XÓA** | Nhờ `deleteRule: .nullify`, giao dịch không bị xóa oan nhưng liên kết `wallet`/`category` trở thành `nil`. | **Không xóa cứng `Wallet` và `Category`** — luôn dùng cờ **`isArchived = true`** (đã có sẵn trên cả 2 model). Giao dịch cũ và giao dịch tạo khi offline vẫn giữ nguyên tên Ví/Danh mục mà không sinh bản ghi mồ côi. |
| **5** | **Giao dịch định kỳ (`RecurringRule`) tự chạy trên cả 2 máy khi offline** | Cả 2 máy đều tự tạo 1 `Transaction` mới → sau khi đồng bộ sẽ bị nhân đôi 2 giao dịch định kỳ giống nhau. | Khi nhận thông báo đồng bộ về (`NSPersistentStoreRemoteChange`), chạy `DataDeduplicator` kiểm tra các giao dịch có cùng `recurringRule.id` trong cùng một chu kỳ ngày (`isDate(..., inSameDayAs:)`) → tự động giữ 1 bản và xóa bản trùng. |

#### Tóm tắt nguyên tắc thiết kế "Không mất tiền khi Offline"
1. **Event Ledger (Sổ cái):** Mọi con số tổng hợp (`Wallet` balance, `SavingsGoal.currentAmount`, `Budget` spent) **luôn tính động từ danh sách `Transaction`**, tuyệt đối không lưu biến số cộng dồn ghi đè.
2. **Archive & Soft Delete:** Dùng `isArchived = true` cho `Wallet`/`Category` và `deletedAt: Date?` cho `Transaction` thay vì xóa cứng ngay lập tức.
3. **Idempotent Deduplication:** Luôn chạy `DataDeduplicator` sau mỗi sự kiện `NSPersistentStoreRemoteChange` cho dữ liệu seed mặc định và giao dịch định kỳ.

---

## 5. Cấu Hình Xcode, Entitlements & `project.yml`

### 5.1. Điều kiện cần
- Tài khoản **Apple Developer Program** (để bật Capability `iCloud / CloudKit` và `Push Notifications`).
- Các thiết bị **iPhone & iPad** đăng nhập chung **Apple ID** và bật **iCloud Drive**.
- `project.yml` đã cấu hình sẵn `TARGETED_DEVICE_FAMILY: "1,2"` cùng đầy đủ 4 hướng xoay màn hình cho iPad (`UISupportedInterfaceOrientations~ipad`) và layout thích ứng `AdaptiveReader` (2 cột cho Dashboard, Sổ thu chi, Ngân sách, Báo cáo, Quick Entry).

### 5.2. File `ManageMoney/Resources/ManageMoney.entitlements`

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>aps-environment</key>
    <string>development</string>
    <key>com.apple.developer.icloud-container-identifiers</key>
    <array>
        <string>iCloud.com.hope.managemoney</string>
    </array>
    <key>com.apple.developer.icloud-services</key>
    <array>
        <string>CloudKit</string>
    </array>
    <key>com.apple.developer.ubiquity-kvstore-identifier</key>
    <string>$(TeamIdentifierPrefix)$(CFBundleIdentifier)</string>
    <key>com.apple.security.application-groups</key>
    <array>
        <string>group.com.hope.managemoney</string>
    </array>
</dict>
</plist>
```

### 5.3. Cập nhật `project.yml`

1. Thêm quyền nhận Silent Push vào `targets.ManageMoney.info.properties`:
   ```yaml
   UIBackgroundModes:
     - remote-notification
   ```
2. Gắn file entitlements cho target `ManageMoney`:
   ```yaml
   entitlements:
     path: ManageMoney/Resources/ManageMoney.entitlements
   ```
3. Khai báo Signing trong `targets.ManageMoney.settings.base`:
   ```yaml
   DEVELOPMENT_TEAM: YOUR_APPLE_TEAM_ID
   CODE_SIGN_STYLE: Automatic
   ```

### 5.4. Deploy Schema trên CloudKit Console (Trước khi lên TestFlight / App Store)
1. Chạy bản Debug trên iPhone thật (đã đăng nhập iCloud) và tạo đủ dữ liệu cho cả 7 model để SwiftData đẩy schema lên môi trường **Development**.
2. Truy cập [CloudKit Console](https://icloud.developer.apple.com/dashboard) → chọn container `iCloud.com.hope.managemoney`.
3. Xác nhận đủ 7 Record Types (`CD_Wallet`, `CD_Category`, `CD_Transaction`, `CD_Tag`, `CD_Budget`, `CD_RecurringRule`, `CD_SavingsGoal`).
4. Chọn **Deploy Schema Changes…** → **Deploy to Production**.

---

## 6. Giao Diện Trạng Thái Đồng Bộ Trong Cài Đặt (`SettingsView`)

Thêm mục **Đồng bộ iCloud** trong `SettingsView.swift`:
- Kiểm tra trạng thái bằng `CKContainer.default().accountStatus()` và hiển thị trực quan:
  - **Đang đồng bộ iCloud** (hiển thị mốc thời gian cập nhật gần nhất).
  - **Chưa đăng nhập iCloud** (gợi ý mở Cài đặt thiết bị → Apple ID → iCloud).
  - **Đang ngoại tuyến** (thông báo dữ liệu đã lưu an toàn trên máy và sẽ tự đồng bộ khi có mạng).
- Giữ song song tính năng **Xuất CSV** để người dùng chủ động sao lưu bất cứ lúc nào.

---

## 7. Checklist Kiểm Thử Trên iPhone & iPad

- [ ] **Sync 2 chiều tức thì (iPhone ↔ iPad):** Thêm giao dịch trên iPhone → tự hiện trên iPad (và ngược lại) trong vòng 2–10 giây không cần tắt mở lại app.
- [ ] **Không trùng dữ liệu mẫu:** Cài mới trên iPad khi iPhone đã có dữ liệu → không bị nhân đôi Ví và Danh mục.
- [ ] **Offline-first (Chế độ máy bay):** Tắt mạng 1 máy (iPhone hoặc iPad), nhập giao dịch song song trên cả 2 máy → bật mạng lại → dữ liệu gộp đủ 100%, số dư ví và `SavingsGoal` khớp hoàn toàn.
- [ ] **Xung đột Sửa / Xóa khi offline:** Máy A (offline) sửa giao dịch X và nạp mục tiêu tiết kiệm; Máy B (online) sửa/xóa giao dịch X → bật mạng lại → kiểm tra LWW đúng theo `updatedAt`, không mất dữ liệu ví/danh mục nhờ `isArchived` và `deletedAt`.
- [ ] **Ảnh hóa đơn (`CKAsset`):** Chụp/đính kèm ảnh hóa đơn trên iPhone → mở xem rõ nét trên màn hình lớn iPad.
- [ ] **Đồng bộ cài đặt:** Đổi `Ngày bắt đầu chu kỳ lương`, `Ngôn ngữ`, `Giao diện` trên iPhone → iPad tự cập nhật theo (riêng Face ID/Touch ID và rung phản hồi giữ độc lập từng máy).
- [ ] **Đa nhiệm trên iPad (Split View / Stage Manager):** Mở ManageMoney song song ứng dụng ngân hàng trên iPad, nhập giao dịch → kiểm tra đồng bộ tức thì sang iPhone.
- [ ] **Sửa & Xóa:** Sửa số tiền hoặc xóa giao dịch trên 1 thiết bị → biểu đồ báo cáo và số dư trên thiết bị kia cập nhật chính xác.

---

## 8. Mở Rộng Chia Sẻ Ví Gia Đình Trên iPhone & iPad (Tùy Chọn Giai Đoạn Sau)

Nếu sau này muốn 2 thành viên dùng **2 Apple ID khác nhau** (vợ/chồng, gia đình dùng iPhone/iPad) cùng ghi chép chung một ví:
- Sử dụng **CloudKit Shared Database (`CKShare`)** kết hợp `UICloudSharingController` gốc của Apple để mời người thân qua iMessage / AirDrop mà vẫn giữ 100% kiến trúc thuần Apple iOS/iPadOS.
