import Foundation
import SwiftData

@Model
final class Tag {
    var id: UUID
    var name: String
    var colorHex: String

    @Relationship(inverse: \Transaction.tags)
    var transactions: [Transaction]?

    init(id: UUID = UUID(), name: String, colorHex: String = "#2563EB") {
        self.id = id
        self.name = name
        self.colorHex = colorHex
    }
}

@Model
final class Transaction {
    var id: UUID
    var typeRaw: String
    var amount: Decimal
    var exchangeRate: Decimal
    var date: Date
    var note: String?
    var createdAt: Date
    var updatedAt: Date

    var wallet: Wallet?
    var toWallet: Wallet?
    var category: Category?
    var tags: [Tag]?
    var recurringRule: RecurringRule?
    var savingsGoal: SavingsGoal?

    @Attribute(.externalStorage)
    var receiptImageData: Data?

    var type: TransactionType {
        get { TransactionType(rawValue: typeRaw) ?? .expense }
        set { typeRaw = newValue.rawValue }
    }

    /// Số tiền quy đổi theo tiền tệ mặc định
    var normalizedAmount: Decimal {
        amount * exchangeRate
    }

    init(
        id: UUID = UUID(),
        type: TransactionType,
        amount: Decimal,
        exchangeRate: Decimal = 1,
        date: Date = .now,
        note: String? = nil,
        wallet: Wallet? = nil,
        toWallet: Wallet? = nil,
        category: Category? = nil,
        tags: [Tag] = [],
        recurringRule: RecurringRule? = nil,
        savingsGoal: SavingsGoal? = nil,
        receiptImageData: Data? = nil
    ) {
        self.id = id
        self.typeRaw = type.rawValue
        self.amount = amount
        self.exchangeRate = exchangeRate
        self.date = date
        self.note = note
        self.wallet = wallet
        self.toWallet = toWallet
        self.category = category
        self.tags = tags
        self.recurringRule = recurringRule
        self.savingsGoal = savingsGoal
        self.receiptImageData = receiptImageData
        self.createdAt = .now
        self.updatedAt = .now
    }
}
