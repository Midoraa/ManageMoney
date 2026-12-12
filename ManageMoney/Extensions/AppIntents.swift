import AppIntents
import Foundation

/// Tích hợp Siri, Shortcuts, Action Button & Apple Pay Automation (§3.9)
struct OpenQuickEntryIntent: AppIntent {
    static var title: LocalizedStringResource = "Ghi chi tiêu nhanh"
    static var description = IntentDescription("Mở ngay màn hình nhập giao dịch siêu tốc.")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        return .result()
    }
}

struct ExpenseAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenQuickEntryIntent(),
            phrases: [
                "Ghi chi tiêu nhanh trong \(.applicationName)",
                "Thêm khoản chi trong \(.applicationName)"
            ],
            shortTitle: "Ghi chi tiêu nhanh",
            systemImageName: "plus.circle.fill"
        )
    }
}
