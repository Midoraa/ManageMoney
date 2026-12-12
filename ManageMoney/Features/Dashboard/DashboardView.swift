import SwiftData
import SwiftUI

struct DashboardView: View {
    @Environment(AppState.self) private var appState
    @Query(sort: \Wallet.sortOrder) private var wallets: [Wallet]
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query private var budgets: [Budget]

    @State private var showWalletsSheet = false
    @State private var showSettingsSheet = false
    @State private var selectedTransactionForEdit: Transaction? = nil

    private var activeWallets: [Wallet] {
        wallets.filter { !$0.isArchived }
    }

    private var currentInterval: DateInterval {
        FinanceCalculator.cycleDateInterval(for: .now, cycleStartDay: appState.cycleStartDay)
    }

    private var totalBalance: Decimal {
        FinanceCalculator.totalAvailableBalance(wallets: activeWallets, transactions: transactions)
    }

    private var cycleSummary: (income: Decimal, expense: Decimal, net: Decimal) {
        FinanceCalculator.summary(transactions: transactions, in: currentInterval)
    }

    private var totalMonthlyBudget: Budget? {
        budgets.first(where: { $0.isTotalBudget }) ?? budgets.first
    }

    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: .now)
        switch hour {
        case 5..<12: return "Chào buổi sáng"
        case 12..<18: return "Chào buổi chiều"
        default: return "Chào buổi tối"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.md) {
                    balanceHeroCard
                    walletsCarouselSection
                    if let budget = totalMonthlyBudget {
                        monthlyBudgetCard(budget)
                    }
                    recentTransactionsCard
                }
                .padding(.horizontal, AppSpacing.md)
                .padding(.top, AppSpacing.xs)
                .padding(.bottom, 100) // Chừa không gian cho Tab Bar + nút (+)
            }
            .background(AppColors.bgCanvas)
            .navigationTitle(greetingText)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        appState.togglePrivacyMode()
                    } label: {
                        Image(systemName: appState.isPrivacyMode ? "eye.slash.fill" : "eye.fill")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(AppColors.textSecondary)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(appState.isPrivacyMode ? "Hiện số dư" : "Ẩn số dư")

                    Button {
                        HapticManager.selection()
                        showSettingsSheet = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(AppColors.textSecondary)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Cài đặt")
                }
            }
            .sheet(isPresented: $showWalletsSheet) {
                WalletsManagementView()
            }
            .sheet(isPresented: $showSettingsSheet) {
                SettingsView()
            }
            .sheet(item: $selectedTransactionForEdit) { tx in
                QuickEntrySheet(editingTransaction: tx)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    // MARK: - 1. Hero Balance Card

    private var balanceHeroCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                HStack {
                    Text("TỔNG SỐ DƯ KHẢ DỤNG")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                    Spacer()
                    Text("Chạm đúp để ẩn")
                        .font(AppTypography.micro)
                        .foregroundStyle(AppColors.textTertiary)
                }

                MoneyText(
                    amount: totalBalance,
                    isPrivate: appState.isPrivacyMode,
                    font: AppTypography.heroAmount,
                    color: AppColors.textPrimary
                )
                .onTapGesture(count: 2) {
                    appState.togglePrivacyMode()
                }

                Divider()
                    .overlay(AppColors.borderSubtle)

                HStack(spacing: AppSpacing.md) {
                    VStack(alignment: .leading, spacing: 2) {
                        Label("Thu kỳ này", systemImage: "arrow.down.left")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                        MoneyText(
                            amount: cycleSummary.income,
                            signed: true,
                            isPrivate: appState.isPrivacyMode,
                            font: AppTypography.bodyBold,
                            color: AppColors.income
                        )
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 2) {
                        Label("Chi kỳ này", systemImage: "arrow.up.right")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                        MoneyText(
                            amount: cycleSummary.expense,
                            forceNegative: true,
                            isPrivate: appState.isPrivacyMode,
                            font: AppTypography.bodyBold,
                            color: AppColors.expense
                        )
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    // MARK: - 2. Wallets Carousel

    private var walletsCarouselSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            HStack {
                Text("Ví của tôi")
                    .font(AppTypography.sectionTitle)
                    .foregroundStyle(AppColors.textPrimary)
                Spacer()
                Button("Quản lý") {
                    HapticManager.selection()
                    showWalletsSheet = true
                }
                .font(AppTypography.subhead)
                .foregroundStyle(AppColors.brandPrimary)
                .frame(minHeight: 36)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppSpacing.sm) {
                    ForEach(activeWallets) { wallet in
                        let bal = FinanceCalculator.balance(for: wallet, transactions: transactions)
                        Button {
                            HapticManager.selection()
                            showWalletsSheet = true
                        } label: {
                            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                                HStack {
                                    CategoryIconBadge(
                                        iconName: wallet.iconName,
                                        colorHex: wallet.colorHex,
                                        diameter: 34,
                                        iconSize: 16
                                    )
                                    Spacer()
                                    if !wallet.includeInTotal {
                                        Image(systemName: "eye.slash")
                                            .font(.system(size: 11))
                                            .foregroundStyle(AppColors.textTertiary)
                                    }
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(wallet.name)
                                        .font(AppTypography.caption)
                                        .foregroundStyle(AppColors.textSecondary)
                                        .lineLimit(1)
                                    MoneyText(
                                        amount: bal,
                                        currencyCode: wallet.currencyCode,
                                        compact: true,
                                        isPrivate: appState.isPrivacyMode,
                                        font: AppTypography.bodyBold,
                                        color: AppColors.textPrimary
                                    )
                                }
                            }
                            .padding(AppSpacing.sm)
                            .frame(width: 140, alignment: .leading)
                            .background(AppColors.bgSurface)
                            .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - 3. Monthly Budget Card with Pace Indicator

    private func monthlyBudgetCard(_ budget: Budget) -> some View {
        let spent = FinanceCalculator.spentAmount(for: budget, transactions: transactions, in: currentInterval)
        let ratio = budget.limitAmount > 0
            ? NSDecimalNumber(decimal: spent / budget.limitAmount).doubleValue
            : 0
        let pace = FinanceCalculator.paceRatio(in: currentInterval)
        let dailySafe = FinanceCalculator.dailySafeSpend(limit: budget.limitAmount, spent: spent, in: currentInterval)
        let remainDays = FinanceCalculator.remainingDays(in: currentInterval)

        return AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                HStack {
                    Text(budget.isTotalBudget ? "Ngân sách tháng này" : "Ngân sách \(budget.category?.name ?? "")")
                        .font(AppTypography.sectionTitle)
                        .foregroundStyle(AppColors.textPrimary)
                    Spacer()
                    Button("Chi tiết") {
                        HapticManager.selection()
                        appState.selectedTab = .budgets
                    }
                    .font(AppTypography.subhead)
                    .foregroundStyle(AppColors.brandPrimary)
                }

                HStack(alignment: .firstTextBaseline) {
                    Text("Đã tiêu ")
                        .font(AppTypography.subhead)
                        .foregroundStyle(AppColors.textSecondary)
                    MoneyText(
                        amount: spent,
                        compact: true,
                        isPrivate: appState.isPrivacyMode,
                        font: AppTypography.bodyBold,
                        color: AppColors.budgetColor(ratio: ratio)
                    )
                    Text(" / ")
                        .font(AppTypography.subhead)
                        .foregroundStyle(AppColors.textSecondary)
                    MoneyText(
                        amount: budget.limitAmount,
                        compact: true,
                        isPrivate: appState.isPrivacyMode,
                        font: AppTypography.subhead,
                        color: AppColors.textSecondary
                    )
                    Spacer()
                    Text("\(Int(ratio * 100))%")
                        .font(AppTypography.caption)
                        .monospacedDigit()
                        .foregroundStyle(AppColors.budgetColor(ratio: ratio))
                }

                BudgetProgressBar(progress: ratio, paceRatio: pace, height: 10)

                HStack {
                    if ratio >= 1.0 {
                        Text("Đã vượt \(CurrencyFormatter.format(spent - budget.limitAmount, isPrivate: appState.isPrivacyMode))")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.expense)
                    } else {
                        Text("An toàn: \(CurrencyFormatter.format(dailySafe, compact: true, isPrivate: appState.isPrivacyMode))/ngày (\(remainDays) ngày tới)")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    Spacer()
                    if ratio > pace + 0.1 && ratio < 1.0 {
                        Text("Tiêu hơi nhanh")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.warning)
                    }
                }
            }
        }
    }

    // MARK: - 4. Recent Transactions Card

    private var recentTransactionsCard: some View {
        let recent = Array(transactions.prefix(5))
        return AppCard(padding: AppSpacing.md) {
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                HStack {
                    Text("Giao dịch gần đây")
                        .font(AppTypography.sectionTitle)
                        .foregroundStyle(AppColors.textPrimary)
                    Spacer()
                    Button("Xem tất cả") {
                        HapticManager.selection()
                        appState.selectedTab = .transactions
                    }
                    .font(AppTypography.subhead)
                    .foregroundStyle(AppColors.brandPrimary)
                }

                if recent.isEmpty {
                    EmptyStateView(
                        icon: "tray",
                        title: "Chưa có giao dịch",
                        subtitle: "Bấm nút + bên dưới để ghi khoản chi đầu tiên trong 3 giây.",
                        buttonTitle: "Ghi giao dịch ngay"
                    ) {
                        appState.showingQuickEntry = true
                    }
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(recent.enumerated()), id: \.element.id) { index, tx in
                            Button {
                                HapticManager.selection()
                                selectedTransactionForEdit = tx
                            } label: {
                                TransactionRowView(
                                    transaction: tx,
                                    isPrivacyMode: appState.isPrivacyMode,
                                    showTimeInsteadOfDate: false
                                )
                            }
                            .buttonStyle(.plain)

                            if index < recent.count - 1 {
                                Divider()
                                    .padding(.leading, 52) // Thụt lề chuẩn §6.1
                                    .overlay(AppColors.borderSubtle)
                            }
                        }
                    }
                }
            }
        }
    }
}
