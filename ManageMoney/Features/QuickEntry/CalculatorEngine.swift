import Foundation

/// Engine máy tính bỏ túi sử dụng 100% Decimal cho màn hình Nhập giao dịch siêu tốc
struct CalculatorEngine {
    enum Operator: String {
        case add = "+"
        case subtract = "-"
        case multiply = "×"
        case divide = "÷"
    }

    private(set) var currentInput: String = "0"
    private(set) var pendingValue: Decimal? = nil
    private(set) var pendingOperator: Operator? = nil
    private var shouldResetOnNextDigit: Bool = false

    var hasPendingExpression: Bool {
        pendingOperator != nil
    }

    var currentDecimal: Decimal {
        Decimal(string: currentInput) ?? 0
    }

    var expressionPreview: String? {
        guard let pendingValue, let pendingOperator else { return nil }
        let left = CurrencyFormatter.format(pendingValue, currencyCode: "VND").replacingOccurrences(of: "\u{00A0}₫", with: "")
        return "\(left) \(pendingOperator.rawValue)"
    }

    mutating func setInitialAmount(_ amount: Decimal) {
        let intVal = NSDecimalNumber(decimal: amount).int64Value
        currentInput = intVal > 0 ? String(intVal) : "0"
        pendingValue = nil
        pendingOperator = nil
        shouldResetOnNextDigit = false
    }

    mutating func tapDigit(_ digit: String) {
        if shouldResetOnNextDigit {
            currentInput = digit
            shouldResetOnNextDigit = false
            return
        }
        guard currentInput.count < 12 else { return }
        if currentInput == "0" {
            currentInput = digit
        } else {
            currentInput.append(digit)
        }
    }

    mutating func tapTripleZero() {
        if shouldResetOnNextDigit || currentInput == "0" {
            return
        }
        guard currentInput.count <= 9 else { return }
        currentInput.append("000")
    }

    mutating func tapBackspace() {
        if shouldResetOnNextDigit {
            currentInput = "0"
            shouldResetOnNextDigit = false
            return
        }
        if currentInput.count <= 1 {
            currentInput = "0"
        } else {
            currentInput.removeLast()
        }
    }

    mutating func tapOperator(_ op: Operator) {
        if pendingOperator != nil && !shouldResetOnNextDigit {
            evaluate()
        }
        pendingValue = currentDecimal
        pendingOperator = op
        shouldResetOnNextDigit = true
    }

    @discardableResult
    mutating func evaluate() -> Decimal {
        guard let left = pendingValue, let op = pendingOperator else {
            return currentDecimal
        }
        let right = currentDecimal
        let result: Decimal

        switch op {
        case .add:
            result = left + right
        case .subtract:
            result = max(0, left - right)
        case .multiply:
            result = left * right
        case .divide:
            if right == 0 {
                result = left
            } else {
                var div = Decimal.zero
                var l = left
                var r = right
                NSDecimalDivide(&div, &l, &r, .plain)
                var rounded = Decimal.zero
                NSDecimalRound(&rounded, &div, 0, .plain)
                result = max(0, rounded)
            }
        }

        let clamped = min(result, Decimal(999_999_999_999))
        var roundedFinal = Decimal.zero
        var mutableClamped = clamped
        NSDecimalRound(&roundedFinal, &mutableClamped, 0, .plain)

        currentInput = NSDecimalNumber(decimal: roundedFinal).stringValue
        pendingValue = nil
        pendingOperator = nil
        shouldResetOnNextDigit = false
        return roundedFinal
    }
}
