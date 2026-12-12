import Foundation
import SwiftData

@Model
final class Budget {
    var id: UUID
    var category: Category? // nil = Ngân sách tổng toàn bộ chi tiêu
    var limitAmount: Decimal
    var periodRaw: String
    var rolloverEnabled: Bool
    var alertThresholdPercent: Int
    var startDate: Date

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
    var id: UUID
    var title: String
    var typeRaw: String
    var amount: Decimal
    var wallet: Wallet?
    var category: Category?
    var frequencyRaw: String
    var interval: Int
    var nextRunDate: Date
    var autoCreate: Bool
    var remindDaysBefore: Int
    var isActive: Bool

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
    var id: UUID
    var name: String
    var targetAmount: Decimal
    var currentAmount: Decimal
    var targetDate: Date?
    var iconName: String
    var colorHex: String
    var isCompleted: Bool

    @Relationship(deleteRule: .nullify, inverse: \Transaction.savingsGoal)
    var contributions: [Transaction]?

    var progress: Double {
        guard targetAmount > 0 else { return 0 }
        return NSDecimalNumber(decimal: currentAmount / targetAmount).doubleValue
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
