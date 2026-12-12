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
        switch self {
        case .expense: return "Chi tiêu"
        case .income: return "Thu nhập"
        case .transfer: return "Chuyển khoản"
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

enum AppAppearance: String, Codable, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "Theo hệ thống"
        case .light: return "Sáng"
        case .dark: return "Tối"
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
        switch self {
        case .dashboard: return "Tổng quan"
        case .transactions: return "Sổ thu chi"
        case .budgets: return "Ngân sách"
        case .analytics: return "Báo cáo"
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
