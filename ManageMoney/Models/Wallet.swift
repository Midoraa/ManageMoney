import Foundation
import SwiftData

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

    var type: WalletType {
        get { WalletType(rawValue: typeRaw) ?? .cash }
        set { typeRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        name: String,
        type: WalletType,
        currencyCode: String = "VND",
        initialBalance: Decimal = 0,
        creditLimit: Decimal? = nil,
        statementDay: Int? = nil,
        dueDay: Int? = nil,
        includeInTotal: Bool = true,
        iconName: String? = nil,
        colorHex: String = "#2563EB",
        sortOrder: Int = 0,
        isArchived: Bool = false
    ) {
        self.id = id
        self.name = name
        self.typeRaw = type.rawValue
        self.currencyCode = currencyCode
        self.initialBalance = initialBalance
        self.creditLimit = creditLimit
        self.statementDay = statementDay
        self.dueDay = dueDay
        self.includeInTotal = includeInTotal
        self.iconName = iconName ?? type.defaultIcon
        self.colorHex = colorHex
        self.sortOrder = sortOrder
        self.isArchived = isArchived
    }
}
