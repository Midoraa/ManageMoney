import Foundation
import SwiftData

@Model
final class Budget {
    var id: UUID = UUID()
    var category: Category? // nil = Ngân sách tổng toàn bộ chi tiêu
    var limitAmount: Decimal = 0
    var periodRaw: String = BudgetPeriod.monthly.rawValue
    var rolloverEnabled: Bool = false
    var alertThresholdPercent: Int = 80
    var startDate: Date = Date.now

    var period: BudgetPeriod {
        get { BudgetPeriod(rawValue: periodRaw) ?? .monthly }
        set { periodRaw = newValue.rawValue }
    }

    var isTotalBudget: Bool {
        category == nil
    }

    init(
        id: UUID = UUID(),
        category: Category? = nil,
        limitAmount: Decimal,
        period: BudgetPeriod = .monthly,
        rolloverEnabled: Bool = false,
        alertThresholdPercent: Int = 80,
        startDate: Date = .now
    ) {
        self.id = id
        self.category = category
        self.limitAmount = limitAmount
        self.periodRaw = period.rawValue
        self.rolloverEnabled = rolloverEnabled
        self.alertThresholdPercent = alertThresholdPercent
        self.startDate = startDate
    }
}

@Model
final class RecurringRule {
    var id: UUID = UUID()
    var title: String = ""
    var typeRaw: String = TransactionType.expense.rawValue
    var amount: Decimal = 0
    var wallet: Wallet?
    var category: Category?
    var frequencyRaw: String = RecurringFrequency.monthly.rawValue
    var interval: Int = 1
    var nextRunDate: Date = Date.now
    var autoCreate: Bool = false
    var remindDaysBefore: Int = 1
    var isActive: Bool = true

    @Relationship(deleteRule: .nullify, inverse: \Transaction.recurringRule)
    var generatedTransactions: [Transaction]?

    var type: TransactionType {
        get { TransactionType(rawValue: typeRaw) ?? .expense }
        set { typeRaw = newValue.rawValue }
    }

    var frequency: RecurringFrequency {
        get { RecurringFrequency(rawValue: frequencyRaw) ?? .monthly }
        set { frequencyRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        title: String,
        type: TransactionType = .expense,
        amount: Decimal,
        wallet: Wallet? = nil,
        category: Category? = nil,
        frequency: RecurringFrequency = .monthly,
        interval: Int = 1,
        nextRunDate: Date = .now,
        autoCreate: Bool = false,
        remindDaysBefore: Int = 1,
        isActive: Bool = true
    ) {
        self.id = id
        self.title = title
        self.typeRaw = type.rawValue
        self.amount = amount
        self.wallet = wallet
        self.category = category
        self.frequencyRaw = frequency.rawValue
        self.interval = interval
        self.nextRunDate = nextRunDate
        self.autoCreate = autoCreate
        self.remindDaysBefore = remindDaysBefore
        self.isActive = isActive
    }
}

@Model
final class SavingsGoal {
    var id: UUID = UUID()
    var name: String = ""
    var targetAmount: Decimal = 0
    /// Số dư gốc ban đầu (không cộng dồn trực tiếp khi nạp thêm; tổng thực tế được tính động từ `contributions` theo Event Ledger)
    var currentAmount: Decimal = 0
    var targetDate: Date?
    var iconName: String = "star.fill"
    var colorHex: String = "#16A34A"
    var isCompleted: Bool = false

    @Relationship(deleteRule: .nullify, inverse: \Transaction.savingsGoal)
    var contributions: [Transaction]?

    /// Tổng số tiền đã tiết kiệm tính động theo Event Ledger (an toàn tuyệt đối khi nạp tiền offline trên nhiều iPhone/iPad)
    var computedSavedAmount: Decimal {
        let ledgerTotal = (contributions ?? [])
            .filter { !$0.isSoftDeleted }
            .reduce(Decimal.zero) { $0 + $1.normalizedAmount }
        return currentAmount + ledgerTotal
    }

    var progress: Double {
        guard targetAmount > 0 else { return 0 }
        return NSDecimalNumber(decimal: computedSavedAmount / targetAmount).doubleValue
    }

    var isGoalReached: Bool {
        isCompleted || (targetAmount > 0 && computedSavedAmount >= targetAmount)
    }

    init(
        id: UUID = UUID(),
        name: String,
        targetAmount: Decimal,
        currentAmount: Decimal = 0,
        targetDate: Date? = nil,
        iconName: String = "star.fill",
        colorHex: String = "#16A34A",
        isCompleted: Bool = false
    ) {
        self.id = id
        self.name = name
        self.targetAmount = targetAmount
        self.currentAmount = currentAmount
        self.targetDate = targetDate
        self.iconName = iconName
        self.colorHex = colorHex
        self.isCompleted = isCompleted
    }
}
