import Foundation
import SwiftData

@Model
final class Tag {
    var id: UUID = UUID()
    var name: String = ""
    var colorHex: String = "#2563EB"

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
    var id: UUID = UUID()
    var typeRaw: String = TransactionType.expense.rawValue
    var amount: Decimal = 0
    var exchangeRate: Decimal = 1
    var date: Date = Date.now
    var note: String?
    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now
    var deletedAt: Date? = nil // Soft Delete: lưu vào "Đã xóa gần đây" 30 ngày để tránh mất dữ liệu khi xung đột offline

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

    var isSoftDeleted: Bool {
        deletedAt != nil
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
        receiptImageData: Data? = nil,
        deletedAt: Date? = nil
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
        self.deletedAt = deletedAt
    }
}
