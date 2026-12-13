import XCTest
@testable import ManageMoney

final class FinanceCalculatorTests: XCTestCase {

    func testWalletBalanceIncludesIncomeExpenseAndTransfers() {
        let cash = Wallet(name: "Tiền mặt", type: .cash, initialBalance: 1_000_000)
        let bank = Wallet(name: "Ngân hàng", type: .bank, initialBalance: 5_000_000)

        let txs = [
            Transaction(type: .expense, amount: 50_000, wallet: cash),
            Transaction(type: .income, amount: 2_000_000, wallet: bank),
            Transaction(type: .transfer, amount: 500_000, wallet: bank, toWallet: cash)
        ]

        XCTAssertEqual(FinanceCalculator.balance(for: cash, transactions: txs), 1_450_000)
        XCTAssertEqual(FinanceCalculator.balance(for: bank, transactions: txs), 6_500_000)
        XCTAssertEqual(FinanceCalculator.totalAvailableBalance(wallets: [cash, bank], transactions: txs), 7_950_000)
    }

    func testTransferExcludedFromIncomeAndExpenseSummary() {
        let cash = Wallet(name: "Tiền mặt", type: .cash, initialBalance: 1_000_000)
        let bank = Wallet(name: "Ngân hàng", type: .bank, initialBalance: 5_000_000)
        let now = Date.now
        let interval = DateInterval(start: now.addingTimeInterval(-3600), end: now.addingTimeInterval(3600))

        let txs = [
            Transaction(type: .income, amount: 10_000_000, date: now, wallet: bank),
            Transaction(type: .expense, amount: 200_000, date: now, wallet: cash),
            Transaction(type: .transfer, amount: 1_000_000, date: now, wallet: bank, toWallet: cash)
        ]

        let summary = FinanceCalculator.summary(transactions: txs, in: interval)
        XCTAssertEqual(summary.income, 10_000_000)
        XCTAssertEqual(summary.expense, 200_000)
        XCTAssertEqual(summary.net, 9_800_000)
    }

    func testCalculatorEngineTripleZeroAndArithmetic() {
        var calc = CalculatorEngine()
        calc.tapDigit("4")
        calc.tapDigit("5")
        calc.tapTripleZero()
        XCTAssertEqual(calc.currentDecimal, 45_000)

        calc.tapOperator(.add)
        calc.tapDigit("1")
        calc.tapDigit("5")
        calc.tapTripleZero()
        XCTAssertEqual(calc.evaluate(), 60_000)

        calc.tapOperator(.divide)
        calc.tapDigit("2")
        XCTAssertEqual(calc.evaluate(), 30_000)
    }

    func testCurrencyFormattingRules() {
        XCTAssertEqual(CurrencyFormatter.format(1_250_000, currencyCode: "VND"), "1.250.000\u{00A0}₫")
        XCTAssertEqual(CurrencyFormatter.format(45_000, currencyCode: "VND", forceNegative: true), "-45.000\u{00A0}₫")
        XCTAssertEqual(CurrencyFormatter.format(500_000, currencyCode: "VND", isPrivate: true), "••••••")
        XCTAssertEqual(CurrencyFormatter.formatCompactVND(12_400_000), "12,4\u{00A0}Tr")
        XCTAssertEqual(CurrencyFormatter.formatCompactVND(450_000), "450k")
    }

    func testSoftDeletedTransactionsExcludedFromBalancesAndSummary() {
        let cash = Wallet(name: "Tiền mặt", type: .cash, initialBalance: 1_000_000)
        let now = Date.now
        let interval = DateInterval(start: now.addingTimeInterval(-3600), end: now.addingTimeInterval(3600))

        let activeTx = Transaction(type: .expense, amount: 100_000, date: now, wallet: cash)
        let deletedTx = Transaction(type: .expense, amount: 400_000, date: now, wallet: cash, deletedAt: now)

        XCTAssertEqual(FinanceCalculator.balance(for: cash, transactions: [activeTx, deletedTx]), 900_000)
        let sum = FinanceCalculator.summary(transactions: [activeTx, deletedTx], in: interval)
        XCTAssertEqual(sum.expense, 100_000)
    }

    func testSavingsGoalComputedAmountUsesEventLedger() {
        let goal = SavingsGoal(name: "Du lịch", targetAmount: 10_000_000)
        let c1 = Transaction(type: .expense, amount: 1_500_000, savingsGoal: goal)
        let c2 = Transaction(type: .expense, amount: 2_500_000, savingsGoal: goal)
        let deletedContribution = Transaction(type: .expense, amount: 500_000, savingsGoal: goal, deletedAt: .now)
        goal.contributions = [c1, c2, deletedContribution]

        XCTAssertEqual(goal.computedSavedAmount, 4_000_000)
        XCTAssertEqual(goal.progress, 0.4, accuracy: 0.0001)
    }
}
