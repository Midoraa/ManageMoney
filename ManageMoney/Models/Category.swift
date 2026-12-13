import Foundation
import SwiftData

@Model
final class Category {
    var id: UUID = UUID()
    var name: String = ""
    var typeRaw: String = TransactionType.expense.rawValue // expense | income
    var iconName: String = "tag.fill"
    var colorHex: String = "#2563EB"
    var sortOrder: Int = 0
    var isSystem: Bool = false
    var isArchived: Bool = false

    var parent: Category?

    @Relationship(deleteRule: .nullify, inverse: \Category.parent)
    var children: [Category]?

    @Relationship(deleteRule: .nullify, inverse: \Transaction.category)
    var transactions: [Transaction]?

    @Relationship(deleteRule: .nullify, inverse: \Budget.category)
    var budgets: [Budget]?

    @Relationship(deleteRule: .nullify, inverse: \RecurringRule.category)
    var recurringRules: [RecurringRule]?

    var type: TransactionType {
        get { TransactionType(rawValue: typeRaw) ?? .expense }
        set { typeRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        name: String,
        type: TransactionType,
        iconName: String,
        colorHex: String,
        sortOrder: Int = 0,
        isSystem: Bool = false,
        isArchived: Bool = false,
        parent: Category? = nil
    ) {
        self.id = id
        self.name = name
        self.typeRaw = type.rawValue
        self.iconName = iconName
        self.colorHex = colorHex
        self.sortOrder = sortOrder
        self.isSystem = isSystem
        self.isArchived = isArchived
        self.parent = parent
    }
}
