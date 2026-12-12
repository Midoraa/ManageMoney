import Foundation
import SwiftUI

enum WalletType: String, Codable, CaseIterable, Identifiable {
    case cash
    case bank
    case ewallet
    case credit
    case savings

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .cash: return "Tiền mặt"
        case .bank: return "Ngân hàng"
        case .ewallet: return "Ví điện tử"
        case .credit: return "Thẻ tín dụng"
        case .savings: return "Tiết kiệm / Đầu tư"
        }
    }

    var defaultIcon: String {
        switch self {
        case .cash: return "banknote.fill"
        case .bank: return "building.columns.fill"
        case .ewallet: return "iphone.gen3.radiowaves.left.and.right"
        case .credit: return "creditcard.fill"
        case .savings: return "leaf.fill"
        }
    }
}

enum TransactionType: String, Codable, CaseIterable, Identifiable {
    case expense
    case income
    case transfer

    var id: String { rawValue }

    var displayName: String {
        displayName(for: .vietnamese)
    }

    func displayName(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.expense, .vietnamese): return "Chi tiêu"
        case (.expense, .english): return "Expense"
        case (.income, .vietnamese): return "Thu nhập"
        case (.income, .english): return "Income"
        case (.transfer, .vietnamese): return "Chuyển khoản"
        case (.transfer, .english): return "Transfer"
        }
    }
}

enum BudgetPeriod: String, Codable, CaseIterable, Identifiable {
    case monthly
    case weekly

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .monthly: return "Hằng tháng"
        case .weekly: return "Hằng tuần"
        }
    }
}

enum RecurringFrequency: String, Codable, CaseIterable, Identifiable {
    case daily
    case weekly
    case monthly
    case yearly

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .daily: return "Hằng ngày"
        case .weekly: return "Hằng tuần"
        case .monthly: return "Hằng tháng"
        case .yearly: return "Hằng năm"
        }
    }
}

enum AppLanguage: String, Codable, CaseIterable, Identifiable {
    case vietnamese = "vi"
    case english = "en"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .vietnamese: return "Tiếng Việt"
        case .english: return "English"
        }
    }

    var flag: String {
        switch self {
        case .vietnamese: return "🇻🇳"
        case .english: return "🇺🇸"
        }
    }

    var locale: Locale {
        switch self {
        case .vietnamese: return Locale(identifier: "vi_VN")
        case .english: return Locale(identifier: "en_US")
        }
    }
}

enum AppAppearance: String, Codable, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var displayName: String {
        displayName(for: .vietnamese)
    }

    func displayName(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.system, .vietnamese): return "Theo hệ thống"
        case (.system, .english): return "System"
        case (.light, .vietnamese): return "Sáng"
        case (.light, .english): return "Light"
        case (.dark, .vietnamese): return "Tối"
        case (.dark, .english): return "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum MainTab: Int, CaseIterable {
    case dashboard = 0
    case transactions = 1
    case budgets = 2
    case analytics = 3

    var title: String {
        title(for: .vietnamese)
    }

    func title(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.dashboard, .vietnamese): return "Tổng quan"
        case (.dashboard, .english): return "Overview"
        case (.transactions, .vietnamese): return "Sổ thu chi"
        case (.transactions, .english): return "Transactions"
        case (.budgets, .vietnamese): return "Ngân sách"
        case (.budgets, .english): return "Budgets"
        case (.analytics, .vietnamese): return "Báo cáo"
        case (.analytics, .english): return "Reports"
        }
    }

    var icon: String {
        switch self {
        case .dashboard: return "house.fill"
        case .transactions: return "list.bullet.rectangle.portrait"
        case .budgets: return "chart.bar.doc.horizontal"
        case .analytics: return "chart.pie.fill"
        }
    }
}
