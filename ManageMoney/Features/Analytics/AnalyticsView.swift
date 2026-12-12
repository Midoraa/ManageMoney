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

    struct MonthlyBar: Identifiable {
        let id = UUID()
        let monthLabel: String
        let type: String
        let amount: Double
    }

    @Environment(AppState.self) private var appState
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]

    @State private var selectedRange: ReportRange = .month
    @State private var exportURL: URL? = nil

    private var activeInterval: DateInterval {
        let cal = Calendar.current
        switch selectedRange {
        case .week:
            return cal.dateInterval(of: .weekOfYear, for: .now) ?? DateInterval(start: .now, duration: 86400 * 7)
        case .month:
            return FinanceCalculator.cycleDateInterval(for: .now, cycleStartDay: appState.cycleStartDay)
        case .year:
            return cal.dateInterval(of: .year, for: .now) ?? DateInterval(start: .now, duration: 86400 * 365)
        }
    }

    private var previousInterval: DateInterval {
        let cal = Calendar.current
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

    private var currentSummary: (income: Decimal, expense: Decimal, net: Decimal) {
        FinanceCalculator.summary(transactions: transactions, in: activeInterval)
    }

    private var previousSummary: (income: Decimal, expense: Decimal, net: Decimal) {
        FinanceCalculator.summary(transactions: transactions, in: previousInterval)
    }

    private var categorySlices: [CategorySlice] {
        let expenses = transactions.filter {
            $0.type == .expense && $0.date >= activeInterval.start && $0.date < activeInterval.end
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
                name: cat?.name ?? "Khác",
                iconName: cat?.iconName ?? "ellipsis.circle.fill",
                colorHex: cat?.colorHex ?? "#6B7280",
                amount: sum,
                share: share
            )
        }
        .sorted { $0.amount > $1.amount }
    }

    private var sixMonthBars: [MonthlyBar] {
        let cal = Calendar.current
        let df = DateFormatter()
        df.locale = Locale(identifier: "vi_VN")
        df.dateFormat = "T.M"

        var bars: [MonthlyBar] = []
        for offset in stride(from: -5, through: 0, by: 1) {
            guard let ref = cal.date(byAdding: .month, value: offset, to: .now) else { continue }
            let interval = FinanceCalculator.cycleDateInterval(for: ref, cycleStartDay: appState.cycleStartDay)
            let sum = FinanceCalculator.summary(transactions: transactions, in: interval)
            let label = df.string(from: ref)
            bars.append(MonthlyBar(monthLabel: label, type: "Thu", amount: NSDecimalNumber(decimal: sum.income).doubleValue))
            bars.append(MonthlyBar(monthLabel: label, type: "Chi", amount: NSDecimalNumber(decimal: sum.expense).doubleValue))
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
                return "Tuyệt vời! Chi tiêu kỳ này giảm \(pct)% so với kỳ trước."
            } else if diff > 0 {
                return "Chi tiêu kỳ này đang tăng \(pct)% so với kỳ trước."
            }
        }
        if let top = categorySlices.first {
            return "Danh mục chi nhiều nhất kỳ này là \(top.name) (\(Int(top.share * 100))%)."
        }
        return "Ghi chép đều đặn để xem xu hướng chi tiêu cá nhân."
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.md) {
                    Picker("Kỳ báo cáo", selection: $selectedRange) {
                        ForEach(ReportRange.allCases) { r in
                            Text(r.rawValue).tag(r)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: selectedRange) { _, _ in HapticManager.selection() }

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
                        summaryCard(title: "Tổng thu", amount: currentSummary.income, color: AppColors.income, signed: true)
                        summaryCard(title: "Tổng chi", amount: currentSummary.expense, color: AppColors.expense, forceNegative: true)
                    }

                    // Donut Chart & Category Ranking
                    AppCard {
                        VStack(alignment: .leading, spacing: AppSpacing.md) {
                            Text("Cơ cấu chi tiêu")
                                .font(AppTypography.sectionTitle)
                                .foregroundStyle(AppColors.textPrimary)

                            if categorySlices.isEmpty {
                                EmptyStateView(
                                    icon: "chart.pie",
                                    title: "Chưa có dữ liệu chi tiêu",
                                    subtitle: "Các khoản chi trong kỳ sẽ được phân tích thành biểu đồ tại đây."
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
                                        Text("Tổng chi")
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
                                                diameter: 34,
                                                iconSize: 16
                                            )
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

                    // 6-Month Bar Chart
                    AppCard {
                        VStack(alignment: .leading, spacing: AppSpacing.md) {
                            Text("So sánh Thu – Chi (6 tháng)")
                                .font(AppTypography.sectionTitle)
                                .foregroundStyle(AppColors.textPrimary)

                            Chart(sixMonthBars) { item in
                                BarMark(
                                    x: .value("Tháng", item.monthLabel),
                                    y: .value("Số tiền", item.amount)
                                )
                                .foregroundStyle(item.type == "Thu" ? AppColors.income : AppColors.expense)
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
                .padding(.horizontal, AppSpacing.md)
                .padding(.bottom, 100)
            }
            .background(LiquidBackdropView())
            .navigationTitle("Báo cáo")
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
