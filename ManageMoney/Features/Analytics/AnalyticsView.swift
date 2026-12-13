import Charts
import SwiftData
import SwiftUI

struct AnalyticsView: View {
    enum ReportRange: String, CaseIterable, Identifiable {
        case week = "Tuần"
        case month = "Tháng"
        case year = "Năm"
        var id: String { rawValue }
    }

    struct CategorySlice: Identifiable {
        let id: UUID
        let name: String
        let iconName: String
        let colorHex: String
        let amount: Decimal
        let share: Double
    }

    struct ComparisonBar: Identifiable {
        let id = UUID()
        let label: String
        let type: String
        let amount: Double
    }

    @Environment(AppState.self) private var appState
    @Environment(\.colorScheme) private var colorScheme
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]

    @State private var selectedRange: ReportRange = .month
    @State private var referenceDate: Date = .now
    @State private var exportURL: URL? = nil

    private var mondayCalendar: Calendar {
        var cal = Calendar.current
        cal.firstWeekday = 2 // Thứ 2
        return cal
    }

    private var activeInterval: DateInterval {
        let cal = mondayCalendar
        switch selectedRange {
        case .week:
            return cal.dateInterval(of: .weekOfYear, for: referenceDate)
                ?? DateInterval(start: cal.startOfDay(for: referenceDate), duration: 86400 * 7)
        case .month:
            return FinanceCalculator.cycleDateInterval(for: referenceDate, cycleStartDay: appState.cycleStartDay, calendar: cal)
        case .year:
            return cal.dateInterval(of: .year, for: referenceDate)
                ?? DateInterval(start: cal.startOfDay(for: referenceDate), duration: 86400 * 365)
        }
    }

    private var previousInterval: DateInterval {
        let cal = mondayCalendar
        switch selectedRange {
        case .week:
            let prev = cal.date(byAdding: .weekOfYear, value: -1, to: activeInterval.start) ?? activeInterval.start
            return DateInterval(start: prev, end: activeInterval.start)
        case .month:
            let prev = cal.date(byAdding: .month, value: -1, to: activeInterval.start) ?? activeInterval.start
            return DateInterval(start: prev, end: activeInterval.start)
        case .year:
            let prev = cal.date(byAdding: .year, value: -1, to: activeInterval.start) ?? activeInterval.start
            return DateInterval(start: prev, end: activeInterval.start)
        }
    }

    private var periodDisplayTitle: String {
        let cal = mondayCalendar
        let df = DateFormatter()
        df.locale = appState.language.locale

        switch selectedRange {
        case .week:
            df.dateFormat = "dd/MM"
            let startStr = df.string(from: activeInterval.start)
            let lastDay = cal.date(byAdding: .day, value: -1, to: activeInterval.end) ?? activeInterval.end
            let endStr = df.string(from: lastDay)
            return "\(startStr) – \(endStr)"
        case .month:
            df.dateFormat = appState.language == .english ? "MMMM yyyy" : "'Tháng' MM / yyyy"
            return df.string(from: referenceDate).capitalized
        case .year:
            df.dateFormat = appState.language == .english ? "yyyy" : "'Năm' yyyy"
            return df.string(from: referenceDate)
        }
    }

    private var currentSummary: (income: Decimal, expense: Decimal, net: Decimal) {
        FinanceCalculator.summary(transactions: transactions, in: activeInterval)
    }

    private var previousSummary: (income: Decimal, expense: Decimal, net: Decimal) {
        FinanceCalculator.summary(transactions: transactions, in: previousInterval)
    }

    private var categorySlices: [CategorySlice] {
        let expenses = transactions.filter {
            !$0.isSoftDeleted && $0.type == .expense && $0.date >= activeInterval.start && $0.date < activeInterval.end
        }
        let total = expenses.reduce(Decimal.zero) { $0 + $1.normalizedAmount }
        guard total > 0 else { return [] }

        let grouped = Dictionary(grouping: expenses) { $0.category?.id ?? UUID() }
        return grouped.compactMap { id, items in
            let sum = items.reduce(Decimal.zero) { $0 + $1.normalizedAmount }
            let cat = items.first?.category
            let share = NSDecimalNumber(decimal: sum / total).doubleValue
            return CategorySlice(
                id: id,
                name: cat?.name ?? appState.t("Khác", en: "Other"),
                iconName: cat?.iconName ?? "ellipsis.circle.fill",
                colorHex: cat?.colorHex ?? "#6B7280",
                amount: sum,
                share: share
            )
        }
        .sorted { $0.amount > $1.amount }
    }

    private var barChartTitle: String {
        switch selectedRange {
        case .week:
            return appState.t("Thu – Chi theo ngày trong tuần", en: "Daily Income vs Expense")
        case .month:
            return appState.t("So sánh Thu – Chi (6 tháng)", en: "Income vs Expense (6 Months)")
        case .year:
            return appState.t("Thu – Chi 12 tháng trong năm", en: "Monthly Income vs Expense")
        }
    }

    /// Biểu đồ cột thay đổi động theo đúng kỳ Tuần (7 ngày) / Tháng (6 tháng) / Năm (12 tháng)
    private var comparisonBars: [ComparisonBar] {
        let cal = mondayCalendar
        var bars: [ComparisonBar] = []
        let incomeLabel = appState.t("Thu", en: "Income")
        let expenseLabel = appState.t("Chi", en: "Expense")

        switch selectedRange {
        case .week:
            let dayLabels = appState.language == .english
                ? ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
                : ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]
            for dayOffset in 0..<7 {
                guard let dayStart = cal.date(byAdding: .day, value: dayOffset, to: activeInterval.start),
                      let dayEnd = cal.date(byAdding: .day, value: 1, to: dayStart) else { continue }
                let sum = FinanceCalculator.summary(transactions: transactions, in: DateInterval(start: dayStart, end: dayEnd))
                bars.append(ComparisonBar(label: dayLabels[dayOffset], type: incomeLabel, amount: NSDecimalNumber(decimal: sum.income).doubleValue))
                bars.append(ComparisonBar(label: dayLabels[dayOffset], type: expenseLabel, amount: NSDecimalNumber(decimal: sum.expense).doubleValue))
            }

        case .month:
            let df = DateFormatter()
            df.locale = appState.language.locale
            df.dateFormat = appState.language == .english ? "MMM" : "'T'M"
            for offset in stride(from: -5, through: 0, by: 1) {
                guard let ref = cal.date(byAdding: .month, value: offset, to: referenceDate) else { continue }
                let interval = FinanceCalculator.cycleDateInterval(for: ref, cycleStartDay: appState.cycleStartDay, calendar: cal)
                let sum = FinanceCalculator.summary(transactions: transactions, in: interval)
                let label = df.string(from: ref)
                bars.append(ComparisonBar(label: label, type: incomeLabel, amount: NSDecimalNumber(decimal: sum.income).doubleValue))
                bars.append(ComparisonBar(label: label, type: expenseLabel, amount: NSDecimalNumber(decimal: sum.expense).doubleValue))
            }

        case .year:
            let year = cal.component(.year, from: referenceDate)
            for month in 1...12 {
                guard let monthStart = cal.date(from: DateComponents(year: year, month: month, day: 1)),
                      let monthEnd = cal.date(byAdding: .month, value: 1, to: monthStart) else { continue }
                let sum = FinanceCalculator.summary(transactions: transactions, in: DateInterval(start: monthStart, end: monthEnd))
                let label = "\(month)"
                bars.append(ComparisonBar(label: label, type: incomeLabel, amount: NSDecimalNumber(decimal: sum.income).doubleValue))
                bars.append(ComparisonBar(label: label, type: expenseLabel, amount: NSDecimalNumber(decimal: sum.expense).doubleValue))
            }
        }
        return bars
    }

    private var smartInsightText: String {
        let curr = currentSummary.expense
        let prev = previousSummary.expense
        if prev > 0 {
            let diff = curr - prev
            let pct = Int(abs(NSDecimalNumber(decimal: diff / prev).doubleValue * 100))
            if diff < 0 {
                return appState.t(
                    "Tuyệt vời! Chi tiêu kỳ này giảm \(pct)% so với kỳ trước.",
                    en: "Great job! Spending is down \(pct)% compared to last period."
                )
            } else if diff > 0 {
                return appState.t(
                    "Chi tiêu kỳ này đang tăng \(pct)% so với kỳ trước.",
                    en: "Spending is up \(pct)% compared to last period."
                )
            }
        }
        if let top = categorySlices.first {
            return appState.t(
                "Danh mục chi nhiều nhất kỳ này là \(top.name) (\(Int(top.share * 100))%).",
                en: "Top spending category this period is \(top.name) (\(Int(top.share * 100))%)."
            )
        }
        return appState.t(
            "Chưa có giao dịch chi tiêu trong kỳ \(periodDisplayTitle).",
            en: "No expenses recorded for \(periodDisplayTitle)."
        )
    }

    var body: some View {
        NavigationStack {
            AdaptiveReader { metrics in
                ScrollView {
                    VStack(spacing: AppSpacing.md) {
                        Group {
                            if metrics.isExpanded {
                                HStack(spacing: AppSpacing.md) {
                                    Picker(appState.t("Kỳ báo cáo", en: "Period"), selection: $selectedRange) {
                                        ForEach(ReportRange.allCases) { r in
                                            Text(rangeTitle(r)).tag(r)
                                        }
                                    }
                                    .pickerStyle(.segmented)
                                    .frame(maxWidth: 320)

                                    periodNavigatorBar
                                }
                            } else {
                                Picker(appState.t("Kỳ báo cáo", en: "Period"), selection: $selectedRange) {
                                    ForEach(ReportRange.allCases) { r in
                                        Text(rangeTitle(r)).tag(r)
                                    }
                                }
                                .pickerStyle(.segmented)

                                periodNavigatorBar
                            }
                        }
                        .onChange(of: selectedRange) { _, _ in
                            HapticManager.selection()
                            referenceDate = .now
                        }

                        // Smart Insight Banner
                        AppCard(padding: AppSpacing.sm) {
                            HStack(spacing: AppSpacing.sm) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(AppColors.brandPrimary)
                                Text(smartInsightText)
                                    .font(AppTypography.subhead)
                                    .foregroundStyle(AppColors.textPrimary)
                                Spacer()
                            }
                        }

                        // Cashflow Summary
                        HStack(spacing: AppSpacing.sm) {
                            summaryCard(title: appState.t("Tổng thu", en: "Total Income"), amount: currentSummary.income, color: AppColors.income, signed: true)
                            summaryCard(title: appState.t("Tổng chi", en: "Total Expense"), amount: currentSummary.expense, color: AppColors.expense, forceNegative: true)
                        }

                        // Biểu đồ: 2 cột song song khi mở màn hình gập, 1 cột khi gập
                        if metrics.isExpanded {
                            HStack(alignment: .top, spacing: metrics.columnSpacing) {
                                donutBreakdownCard
                                    .frame(maxWidth: .infinity)
                                comparisonBarCard
                                    .frame(maxWidth: .infinity)
                            }
                        } else {
                            donutBreakdownCard
                            comparisonBarCard
                        }
                    }
                    .frame(maxWidth: AdaptiveBreakpoint.maxReadableWidth)
                    .padding(.horizontal, metrics.horizontalPadding)
                    .padding(.bottom, AppSpacing.xl)
                    .frame(maxWidth: .infinity)
                }
            }
            .background(LiquidBackdropView())
            .withQuickAddAction {
                appState.showingQuickEntry = true
            }
            .navigationTitle(appState.t("Báo cáo", en: "Reports"))
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if let url = exportURL {
                        ShareLink(item: url) {
                            Image(systemName: "square.and.arrow.up")
                        }
                    } else {
                        Button {
                            HapticManager.selection()
                            exportURL = ExportService.exportCSV(transactions: transactions)
                        } label: {
                            Label("Xuất CSV", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            }
            .onAppear {
                exportURL = ExportService.exportCSV(transactions: transactions)
            }
        }
    }

    // MARK: - Chart Cards

    private var donutBreakdownCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                Text(appState.t("Cơ cấu chi tiêu", en: "Spending Breakdown"))
                    .font(AppTypography.sectionTitle)
                    .foregroundStyle(AppColors.textPrimary)

                if categorySlices.isEmpty {
                    EmptyStateView(
                        icon: "chart.pie",
                        title: appState.t("Chưa có dữ liệu chi tiêu", en: "No spending data"),
                        subtitle: appState.t(
                            "Các khoản chi trong kỳ sẽ được phân tích thành biểu đồ tại đây.",
                            en: "Expenses in this period will be broken down here."
                        )
                    )
                } else {
                    Chart(categorySlices) { slice in
                        SectorMark(
                            angle: .value("Số tiền", NSDecimalNumber(decimal: slice.amount).doubleValue),
                            innerRadius: .ratio(0.62),
                            angularInset: 2
                        )
                        .foregroundStyle(Color(hex: slice.colorHex))
                        .cornerRadius(4)
                    }
                    .frame(height: 200)
                    .chartBackground { _ in
                        VStack(spacing: 2) {
                            Text(appState.t("Tổng chi", en: "Total"))
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textSecondary)
                            MoneyText(
                                amount: currentSummary.expense,
                                compact: true,
                                isPrivate: appState.isPrivacyMode,
                                font: AppTypography.cardAmount,
                                color: AppColors.textPrimary
                            )
                        }
                    }

                    VStack(spacing: AppSpacing.sm) {
                        ForEach(categorySlices) { slice in
                            HStack(spacing: AppSpacing.sm) {
                                CategoryIconBadge(
                                    iconName: slice.iconName,
                                    colorHex: slice.colorHex,
                                    diameter: 32,
                                    iconSize: 16
                                )
                                if colorScheme == .dark {
                                    Circle()
                                        .fill(Color(hex: slice.colorHex))
                                        .frame(width: 6, height: 6)
                                }
                                Text(slice.name)
                                    .font(AppTypography.body)
                                    .foregroundStyle(AppColors.textPrimary)
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    MoneyText(
                                        amount: slice.amount,
                                        isPrivate: appState.isPrivacyMode,
                                        font: AppTypography.bodyBold,
                                        color: AppColors.textPrimary
                                    )
                                    Text("\(Int(slice.share * 100))%")
                                        .font(AppTypography.caption)
                                        .monospacedDigit()
                                        .foregroundStyle(AppColors.textSecondary)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var comparisonBarCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                Text(barChartTitle)
                    .font(AppTypography.sectionTitle)
                    .foregroundStyle(AppColors.textPrimary)

                let incomeLabel = appState.t("Thu", en: "Income")
                Chart(comparisonBars) { item in
                    BarMark(
                        x: .value("Kỳ", item.label),
                        y: .value("Số tiền", item.amount)
                    )
                    .foregroundStyle(item.type == incomeLabel ? AppColors.income : AppColors.expense)
                    .position(by: .value("Loại", item.type))
                    .cornerRadius(4)
                }
                .frame(height: 190)
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisGridLine()
                        if let v = value.as(Double.self) {
                            AxisValueLabel {
                                Text(appState.isPrivacyMode ? "••" : CurrencyFormatter.formatCompactVND(Decimal(v)))
                                    .font(AppTypography.micro)
                                    .monospacedDigit()
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Period Navigator

    private var periodNavigatorBar: some View {
        HStack {
            Button {
                shiftPeriod(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 40, height: 36)
                    .contentShape(Rectangle())
            }

            Spacer()

            Text(periodDisplayTitle)
                .font(AppTypography.bodyBold)
                .monospacedDigit()
                .foregroundStyle(AppColors.textPrimary)

            Spacer()

            Button {
                shiftPeriod(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 40, height: 36)
                    .contentShape(Rectangle())
            }
        }
        .padding(.horizontal, AppSpacing.xs)
        .padding(.vertical, 2)
        .liquidGlassCapsule(material: .ultraThinMaterial, showShadow: false)
    }

    private func shiftPeriod(by value: Int) {
        HapticManager.selection()
        let cal = mondayCalendar
        withAnimation(AppAnimation.quickSpring) {
            switch selectedRange {
            case .week:
                referenceDate = cal.date(byAdding: .weekOfYear, value: value, to: referenceDate) ?? referenceDate
            case .month:
                referenceDate = cal.date(byAdding: .month, value: value, to: referenceDate) ?? referenceDate
            case .year:
                referenceDate = cal.date(byAdding: .year, value: value, to: referenceDate) ?? referenceDate
            }
        }
    }

    private func rangeTitle(_ r: ReportRange) -> String {
        switch r {
        case .week: return appState.t("Tuần", en: "Week")
        case .month: return appState.t("Tháng", en: "Month")
        case .year: return appState.t("Năm", en: "Year")
        }
    }

    private func summaryCard(title: String, amount: Decimal, color: Color, signed: Bool = false, forceNegative: Bool = false) -> some View {
        AppCard(padding: AppSpacing.sm) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
                MoneyText(
                    amount: amount,
                    signed: signed,
                    forceNegative: forceNegative,
                    compact: true,
                    isPrivate: appState.isPrivacyMode,
                    font: AppTypography.cardAmount,
                    color: color
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
