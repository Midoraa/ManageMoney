import SwiftData
import SwiftUI

struct BudgetsTabView: View {
    enum Segment: String, CaseIterable, Identifiable {
        case budgets = "Ngân sách"
        case recurring = "Định kỳ"
        case goals = "Mục tiêu"
        var id: String { rawValue }
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    @Query private var budgets: [Budget]
    @Query(sort: \RecurringRule.nextRunDate) private var recurringRules: [RecurringRule]
    @Query private var goals: [SavingsGoal]
    @Query private var transactions: [Transaction]
    @Query(sort: \Wallet.sortOrder) private var wallets: [Wallet]

    @State private var selectedSegment: Segment = .budgets
    @State private var showAddBudget = false
    @State private var showAddRecurring = false
    @State private var showAddGoal = false
    @State private var goalToTopUp: SavingsGoal? = nil
    @State private var topUpAmountText = ""

    private var currentInterval: DateInterval {
        FinanceCalculator.cycleDateInterval(for: .now, cycleStartDay: appState.cycleStartDay)
    }

    var body: some View {
        NavigationStack {
            AdaptiveReader { metrics in
                VStack(spacing: AppSpacing.sm) {
                    Picker(appState.t("Chuyên mục", en: "Section"), selection: $selectedSegment) {
                        ForEach(Segment.allCases) { seg in
                            Text(segmentTitle(seg)).tag(seg)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: metrics.isExpanded ? 480 : .infinity)
                    .padding(.horizontal, metrics.horizontalPadding)
                    .onChange(of: selectedSegment) { _, _ in HapticManager.selection() }

                    ScrollView {
                        LazyVGrid(columns: metrics.gridColumns, spacing: AppSpacing.md) {
                            switch selectedSegment {
                            case .budgets:
                                budgetsContent
                            case .recurring:
                                recurringContent
                            case .goals:
                                goalsContent
                            }
                        }
                        .frame(maxWidth: AdaptiveBreakpoint.maxReadableWidth)
                        .padding(.horizontal, metrics.horizontalPadding)
                        .padding(.bottom, AppSpacing.xl)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .background(LiquidBackdropView())
            .withQuickAddAction {
                appState.showingQuickEntry = true
            }
            .navigationTitle(appState.t("Kế hoạch tài chính", en: "Financial Plan"))
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        HapticManager.selection()
                        switch selectedSegment {
                        case .budgets: showAddBudget = true
                        case .recurring: showAddRecurring = true
                        case .goals: showAddGoal = true
                        }
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(AppColors.textPrimary)
                    }
                }
            }
            .sheet(isPresented: $showAddBudget) {
                AddBudgetSheet()
                    .compactBottomSheet()
            }
            .sheet(isPresented: $showAddRecurring) {
                AddRecurringSheet()
                    .compactBottomSheet()
            }
            .sheet(isPresented: $showAddGoal) {
                AddGoalSheet()
                    .compactBottomSheet()
            }
            .alert("Nạp tiền vào mục tiêu", isPresented: Binding(
                get: { goalToTopUp != nil },
                set: { if !$0 { goalToTopUp = nil } }
            )) {
                TextField("Số tiền nạp (VND)", text: $topUpAmountText)
                    .keyboardType(.numberPad)
                Button("Hủy", role: .cancel) { goalToTopUp = nil }
                Button("Nạp ngay") {
                    if let g = goalToTopUp, let amt = Decimal(string: topUpAmountText), amt > 0 {
                        topUpGoal(g, amount: amt)
                    }
                    goalToTopUp = nil
                    topUpAmountText = ""
                }
            }
        }
    }

    // MARK: - 1. Budgets Content

    @ViewBuilder
    private var budgetsContent: some View {
        if budgets.isEmpty {
            EmptyStateView(
                icon: "chart.bar.doc.horizontal",
                title: "Chưa có ngân sách",
                subtitle: "Đặt hạn mức chi tiêu theo tháng để nhận cảnh báo sớm khi chạm 80%.",
                buttonTitle: "Tạo ngân sách"
            ) { showAddBudget = true }
        } else {
            let pace = FinanceCalculator.paceRatio(in: currentInterval)
            let sorted = budgets.sorted { ($0.isTotalBudget ? 0 : 1) < ($1.isTotalBudget ? 0 : 1) }

            ForEach(sorted) { budget in
                let spent = FinanceCalculator.spentAmount(for: budget, transactions: transactions, in: currentInterval)
                let ratio = budget.limitAmount > 0 ? NSDecimalNumber(decimal: spent / budget.limitAmount).doubleValue : 0
                let safeDaily = FinanceCalculator.dailySafeSpend(limit: budget.limitAmount, spent: spent, in: currentInterval)

                AppCard {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        HStack(spacing: AppSpacing.sm) {
                            CategoryIconBadge(
                                iconName: budget.category?.iconName ?? "chart.pie.fill",
                                colorHex: budget.category?.colorHex ?? "#2563EB",
                                diameter: 38,
                                iconSize: 18
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(budget.isTotalBudget ? "Ngân sách tổng tháng" : (budget.category?.name ?? "Danh mục"))
                                    .font(AppTypography.bodyBold)
                                    .foregroundStyle(AppColors.textPrimary)
                                Text(budget.period.displayName + (budget.rolloverEnabled ? " · Cộng dồn dư" : ""))
                                    .font(AppTypography.caption)
                                    .foregroundStyle(AppColors.textSecondary)
                            }
                            Spacer()
                            Text("\(Int(ratio * 100))%")
                                .font(AppTypography.bodyBold)
                                .monospacedDigit()
                                .foregroundStyle(AppColors.budgetColor(ratio: ratio))
                        }

                        BudgetProgressBar(progress: ratio, paceRatio: pace, height: 8)

                        HStack {
                            MoneyText(
                                amount: spent,
                                compact: true,
                                isPrivate: appState.isPrivacyMode,
                                font: AppTypography.caption,
                                color: AppColors.textPrimary
                            )
                            Text("/")
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textTertiary)
                            MoneyText(
                                amount: budget.limitAmount,
                                compact: true,
                                isPrivate: appState.isPrivacyMode,
                                font: AppTypography.caption,
                                color: AppColors.textSecondary
                            )
                            Spacer()
                            if ratio >= 1.0 {
                                Text("Vượt \(CurrencyFormatter.format(spent - budget.limitAmount, compact: true, isPrivate: appState.isPrivacyMode))")
                                    .font(AppTypography.caption)
                                    .foregroundStyle(AppColors.expense)
                            } else {
                                Text("Còn \(CurrencyFormatter.format(safeDaily, compact: true, isPrivate: appState.isPrivacyMode))/ngày")
                                    .font(AppTypography.caption)
                                    .foregroundStyle(AppColors.textSecondary)
                            }
                        }
                    }
                }
                .contextMenu {
                    Button(role: .destructive) {
                        modelContext.delete(budget)
                        try? modelContext.save()
                    } label: {
                        Label("Xóa ngân sách", systemImage: "trash")
                    }
                }
            }
        }
    }

    // MARK: - 2. Recurring Content

    @ViewBuilder
    private var recurringContent: some View {
        if recurringRules.isEmpty {
            EmptyStateView(
                icon: "repeat.circle",
                title: "Chưa có lịch định kỳ",
                subtitle: "Tự động nhắc tiền thuê nhà, điện nước, Netflix hoặc lương hằng tháng.",
                buttonTitle: "Tạo lịch định kỳ"
            ) { showAddRecurring = true }
        } else {
            ForEach(recurringRules) { rule in
                AppCard {
                    HStack(spacing: AppSpacing.sm) {
                        CategoryIconBadge(
                            iconName: rule.category?.iconName ?? "repeat",
                            colorHex: rule.category?.colorHex ?? "#2563EB",
                            diameter: 40,
                            iconSize: 18
                        )
                        VStack(alignment: .leading, spacing: 2) {
                            Text(rule.title)
                                .font(AppTypography.bodyMedium)
                                .foregroundStyle(AppColors.textPrimary)
                            Text("\(rule.frequency.displayName) · Kỳ tới: \(formattedDate(rule.nextRunDate))")
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textSecondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 6) {
                            MoneyText(
                                amount: rule.amount,
                                signed: rule.type == .income,
                                forceNegative: rule.type == .expense,
                                compact: true,
                                isPrivate: appState.isPrivacyMode,
                                font: AppTypography.bodyBold,
                                color: rule.type == .income ? AppColors.income : AppColors.textPrimary
                            )
                            Button("Ghi ngay") {
                                executeRecurringRule(rule)
                            }
                            .font(AppTypography.caption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(AppColors.brandPrimarySoft)
                            .foregroundStyle(AppColors.brandPrimary)
                            .clipShape(Capsule())
                        }
                    }
                }
            }
        }
    }

    // MARK: - 3. Savings Goals Content

    @ViewBuilder
    private var goalsContent: some View {
        if goals.isEmpty {
            EmptyStateView(
                icon: "star.circle",
                title: "Chưa có mục tiêu tiết kiệm",
                subtitle: "Tạo hũ tiết kiệm cho du lịch, mua sắm hoặc quỹ dự phòng.",
                buttonTitle: "Tạo mục tiêu"
            ) { showAddGoal = true }
        } else {
            ForEach(goals) { goal in
                AppCard {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        HStack(spacing: AppSpacing.sm) {
                            CategoryIconBadge(
                                iconName: goal.iconName,
                                colorHex: goal.colorHex,
                                diameter: 40,
                                iconSize: 18
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(goal.name)
                                    .font(AppTypography.bodyBold)
                                    .foregroundStyle(AppColors.textPrimary)
                                if let targetDate = goal.targetDate {
                                    Text("Đích đến: \(formattedDate(targetDate))")
                                        .font(AppTypography.caption)
                                        .foregroundStyle(AppColors.textSecondary)
                                }
                            }
                            Spacer()
                            Button("Nạp tiền") {
                                HapticManager.selection()
                                goalToTopUp = goal
                            }
                            .font(AppTypography.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(AppColors.brandPrimarySoft)
                            .foregroundStyle(AppColors.brandPrimary)
                            .clipShape(Capsule())
                        }

                        BudgetProgressBar(progress: min(goal.progress, 1.0), paceRatio: 0, height: 8)

                        HStack {
                            MoneyText(
                                amount: goal.computedSavedAmount,
                                compact: true,
                                isPrivate: appState.isPrivacyMode,
                                font: AppTypography.caption,
                                color: AppColors.income
                            )
                            Text("/")
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textTertiary)
                            MoneyText(
                                amount: goal.targetAmount,
                                compact: true,
                                isPrivate: appState.isPrivacyMode,
                                font: AppTypography.caption,
                                color: AppColors.textSecondary
                            )
                            Spacer()
                            Text("\(Int(goal.progress * 100))%")
                                .font(AppTypography.caption)
                                .monospacedDigit()
                                .foregroundStyle(AppColors.income)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Actions

    private func executeRecurringRule(_ rule: RecurringRule) {
        let today = Date.now
        let cal = Calendar.current
        // Chống tạo trùng giao dịch định kỳ trong cùng chu kỳ ngày khi đồng bộ đa thiết bị
        let alreadyRecordedToday = (rule.generatedTransactions ?? []).contains {
            !$0.isSoftDeleted && cal.isDate($0.date, inSameDayAs: today)
        }
        if !alreadyRecordedToday {
            let tx = Transaction(
                type: rule.type,
                amount: rule.amount,
                date: today,
                note: rule.title,
                wallet: rule.wallet ?? wallets.first,
                category: rule.category,
                recurringRule: rule
            )
            modelContext.insert(tx)
        }
        rule.nextRunDate = FinanceCalculator.nextOccurrenceDate(
            from: rule.nextRunDate,
            frequency: rule.frequency,
            interval: rule.interval
        )
        try? modelContext.save()
        HapticManager.success()
    }

    private func topUpGoal(_ goal: SavingsGoal, amount: Decimal) {
        // Event Ledger: chỉ ghi Transaction đóng góp (không cộng dồn trực tiếp vào goal.currentAmount để tránh conflict offline)
        let tx = Transaction(
            type: .expense,
            amount: amount,
            date: .now,
            note: "Tiết kiệm: \(goal.name)",
            wallet: wallets.first,
            savingsGoal: goal
        )
        modelContext.insert(tx)
        try? modelContext.save()
        if goal.computedSavedAmount >= goal.targetAmount {
            goal.isCompleted = true
            try? modelContext.save()
        }
        HapticManager.success()
    }

    private func segmentTitle(_ seg: Segment) -> String {
        switch seg {
        case .budgets: return appState.t("Ngân sách", en: "Budgets")
        case .recurring: return appState.t("Định kỳ", en: "Recurring")
        case .goals: return appState.t("Mục tiêu", en: "Goals")
        }
    }

    private func formattedDate(_ date: Date) -> String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "vi_VN")
        df.dateFormat = "dd/MM/yyyy"
        return df.string(from: date)
    }
}
