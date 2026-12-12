import Foundation

/// Định dạng tiền tệ tuân thủ bo-rule-giao-dien-ios.md §3.2
enum CurrencyFormatter {
    private static let nonBreakingSpace = "\u{00A0}"

    static func format(
        _ amount: Decimal,
        currencyCode: String = "VND",
        signed: Bool = false,
        forceNegative: Bool = false,
        compact: Bool = false,
        isPrivate: Bool = false
    ) -> String {
        if isPrivate {
            return "••••••"
        }

        let isNegative = forceNegative || amount < 0
        let absAmount = amount < 0 ? -amount : amount

        let signPrefix: String
        if forceNegative || (signed && isNegative) {
            signPrefix = "-"
        } else if signed && absAmount > 0 {
            signPrefix = "+"
        } else {
            signPrefix = ""
        }

        if compact && currencyCode == "VND" {
            return signPrefix + formatCompactVND(absAmount)
        }

        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.groupingSeparator = "."
        formatter.decimalSeparator = ","

        if currencyCode == "VND" {
            formatter.maximumFractionDigits = 0
            formatter.minimumFractionDigits = 0
            let formatted = formatter.string(from: absAmount as NSDecimalNumber) ?? "0"
            return "\(signPrefix)\(formatted)\(nonBreakingSpace)₫"
        } else {
            formatter.maximumFractionDigits = 2
            formatter.minimumFractionDigits = 0
            let formatted = formatter.string(from: absAmount as NSDecimalNumber) ?? "0"
            return "\(signPrefix)\(symbol(for: currencyCode))\(formatted)"
        }
    }

    static func formatCompactVND(_ absAmount: Decimal) -> String {
        let doubleValue = NSDecimalNumber(decimal: absAmount).doubleValue
        if doubleValue >= 1_000_000_000 {
            let value = doubleValue / 1_000_000_000
            return String(format: "%.2f Tỷ", value).replacingOccurrences(of: ".", with: ",")
        } else if doubleValue >= 1_000_000 {
            let value = doubleValue / 1_000_000
            let formatted = value.truncatingRemainder(dividingBy: 1) == 0
                ? String(format: "%.0f", value)
                : String(format: "%.2f", value)
                    .replacingOccurrences(of: "0$", with: "", options: .regularExpression)
                    .replacingOccurrences(of: ".", with: ",")
            return "\(formatted)\(nonBreakingSpace)Tr"
        } else if doubleValue >= 1_000 {
            let value = doubleValue / 1_000
            let formatted = value.truncatingRemainder(dividingBy: 1) == 0
                ? String(format: "%.0f", value)
                : String(format: "%.1f", value).replacingOccurrences(of: ".", with: ",")
            return "\(formatted)k"
        } else {
            return "\(Int(doubleValue))₫"
        }
    }

    static func symbol(for currencyCode: String) -> String {
        switch currencyCode.uppercased() {
        case "VND": return "₫"
        case "USD": return "$"
        case "EUR": return "€"
        case "JPY": return "¥"
        default: return "\(currencyCode) "
        }
    }
}
