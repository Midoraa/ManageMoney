import Foundation
import SwiftData

/// Pure financial calculation engine — sử dụng 100% kiểu Decimal
enum FinanceCalculator {

    /// Tính số dư hiện tại của một ví (tự động bỏ qua các giao dịch đã xóa mềm)
    static func balance(for wallet: Wallet, transactions: [Transaction]) -> Decimal {
        var total = wallet.initialBalance
        for tx in transactions where !tx.isSoftDeleted {
            switch tx.type {
            case .expense:
                if tx.wallet?.id == wallet.id {
                    total -= tx.amount
                }
            case .income:
                if tx.wallet?.id == wallet.id {
                    total += tx.amount
                }
            case .transfer:
                if tx.wallet?.id == wallet.id {
                    total -= tx.amount
                }
                if tx.toWallet?.id == wallet.id {
                    total += tx.amount
                }
            }
        }
        return total
    }

    /// Tổng số dư khả dụng của các ví được bật `includeInTotal`
    static func totalAvailableBalance(wallets: [Wallet], transactions: [Transaction]) -> Decimal {
        wallets
            .filter { $0.includeInTotal && !$0.isArchived }
            .reduce(Decimal.zero) { partial, wallet in
                partial + balance(for: wallet, transactions: transactions)
            }
    }

    /// Xác định khoảng ngày của chu kỳ tháng (hỗ trợ ngày bắt đầu chu kỳ tùy chỉnh như ngày nhận lương)
    static func cycleDateInterval(
        for referenceDate: Date,
        cycleStartDay: Int,
        calendar: Calendar = .current
    ) -> DateInterval {
        let clampedStart = min(max(cycleStartDay, 1), 28)
        let components = calendar.dateComponents([.year, .month, .day], from: referenceDate)
        let year = components.year ?? 2026
        let month = components.month ?? 1
        let day = components.day ?? 1

        var startComponents = DateComponents(year: year, month: month, day: clampedStart)
        if day < clampedStart {
            if let prevMonth = calendar.date(byAdding: .month, value: -1, to: referenceDate) {
                let prevComps = calendar.dateComponents([.year, .month], from: prevMonth)
                startComponents.year = prevComps.year
                startComponents.month = prevComps.month
            }
        }

        let startDate = calendar.date(from: startComponents) ?? calendar.startOfDay(for: referenceDate)
        let nextCycleStart = calendar.date(byAdding: .month, value: 1, to: startDate) ?? startDate.addingTimeInterval(86400 * 30)
        return DateInterval(start: startDate, end: nextCycleStart)
    }

    /// Tỷ lệ thời gian đã trôi qua trong khoảng DateInterval (dùng cho Pace Marker của thanh ngân sách)
    static func paceRatio(in interval: DateInterval, now: Date = .now) -> Double {
        let totalDuration = interval.duration
        guard totalDuration > 0 else { return 0 }
        let elapsed = now.timeIntervalSince(interval.start)
        return min(max(elapsed / totalDuration, 0), 1)
    }

    /// Số ngày còn lại trong chu kỳ (tối thiểu 1 ngày để chia hạn mức chi/ngày)
    static func remainingDays(in interval: DateInterval, now: Date = .now, calendar: Calendar = .current) -> Int {
        let today = calendar.startOfDay(for: now)
        let endDay = calendar.startOfDay(for: interval.end)
        let days = calendar.dateComponents([.day], from: today, to: endDay).day ?? 1
        return max(days, 1)
    }

    /// Tổng thu & tổng chi trong 1 khoảng thời gian (không tính Chuyển khoản nội bộ)
    static func summary(
        transactions: [Transaction],
        in interval: DateInterval
    ) -> (income: Decimal, expense: Decimal, net: Decimal) {
        var totalIncome: Decimal = 0
        var totalExpense: Decimal = 0

        for tx in transactions where !tx.isSoftDeleted && tx.date >= interval.start && tx.date < interval.end {
            switch tx.type {
            case .income:
                totalIncome += tx.normalizedAmount
            case .expense:
                totalExpense += tx.normalizedAmount
            case .transfer:
                break
            }
        }
        return (totalIncome, totalExpense, totalIncome - totalExpense)
    }

    /// Tính số tiền đã tiêu cho một Ngân sách trong chu kỳ
    static func spentAmount(
        for budget: Budget,
        transactions: [Transaction],
        in interval: DateInterval
    ) -> Decimal {
        transactions
            .filter { tx in
                guard !tx.isSoftDeleted,
                      tx.type == .expense,
                      tx.date >= interval.start,
                      tx.date < interval.end else { return false }
                if let budgetCategory = budget.category {
                    return tx.category?.id == budgetCategory.id || tx.category?.parent?.id == budgetCategory.id
                }
                return true // Ngân sách tổng
            }
            .reduce(Decimal.zero) { $0 + $1.normalizedAmount }
    }

    /// Gợi ý số tiền an toàn mỗi ngày còn lại
    static func dailySafeSpend(
        limit: Decimal,
        spent: Decimal,
        in interval: DateInterval,
        now: Date = .now
    ) -> Decimal {
        let remaining = limit - spent
        guard remaining > 0 else { return 0 }
        let days = Decimal(remainingDays(in: interval, now: now))
        var result = Decimal.zero
        var mutableRemaining = remaining
        var mutableDays = days
        NSDecimalDivide(&result, &mutableRemaining, &mutableDays, .plain)
        var rounded = Decimal.zero
        NSDecimalRound(&rounded, &result, 0, .down)
        return rounded
    }

    /// Gợi ý thông minh sắp xếp danh mục theo khung giờ & tần suất
    static func smartSortedCategories(
        _ categories: [Category],
        type: TransactionType,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [Category] {
        let filtered = categories.filter { $0.type == type && !$0.isArchived }
        let hour = calendar.component(.hour, from: now)

        return filtered.sorted { lhs, rhs in
            let lhsBoost = timeBoostScore(categoryName: lhs.name, hour: hour)
            let rhsBoost = timeBoostScore(categoryName: rhs.name, hour: hour)
            if lhsBoost != rhsBoost {
                return lhsBoost > rhsBoost
            }
            return lhs.sortOrder < rhs.sortOrder
        }
    }

    private static func timeBoostScore(categoryName: String, hour: Int) -> Int {
        let lower = categoryName.lowercased()
        if (6...10).contains(hour) {
            if lower.contains("cà phê") || lower.contains("ăn uống") || lower.contains("ăn sáng") { return 2 }
            if lower.contains("di chuyển") { return 1 }
        } else if (11...14).contains(hour) {
            if lower.contains("ăn uống") || lower.contains("cà phê") { return 2 }
        } else if (17...22).contains(hour) {
            if lower.contains("ăn uống") || lower.contains("mua sắm") || lower.contains("giải trí") { return 2 }
        }
        return 0
    }

    /// Tính ngày lặp tiếp theo cho RecurringRule
    static func nextOccurrenceDate(
        from date: Date,
        frequency: RecurringFrequency,
        interval: Int = 1,
        calendar: Calendar = .current
    ) -> Date {
        switch frequency {
        case .daily:
            return calendar.date(byAdding: .day, value: interval, to: date) ?? date
        case .weekly:
            return calendar.date(byAdding: .weekOfYear, value: interval, to: date) ?? date
        case .monthly:
            return calendar.date(byAdding: .month, value: interval, to: date) ?? date
        case .yearly:
            return calendar.date(byAdding: .year, value: interval, to: date) ?? date
        }
    }
}
