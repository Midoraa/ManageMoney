import Foundation
import SwiftData

@Model
final class Wallet {
    var id: UUID
    var name: String
    var typeRaw: String
    var currencyCode: String
    var initialBalance: Decimal
    var creditLimit: Decimal?
    var statementDay: Int?
    var dueDay: Int?
    var includeInTotal: Bool
    var iconName: String
    var colorHex: String
    var sortOrder: Int
    var isArchived: Bool

    @Relationship(deleteRule: .nullify, inverse: \Transaction.wallet)
    var outgoingTransactions: [Transaction]?

    @Relationship(deleteRule: .nullify, inverse: \Transaction.toWallet)
    var incomingTransfers: [Transaction]?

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
