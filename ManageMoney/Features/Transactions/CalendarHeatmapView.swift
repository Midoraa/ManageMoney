import SwiftUI

struct CalendarHeatmapView: View {
    let referenceMonth: Date
    let transactions: [Transaction]
    @Binding var selectedDay: Date?
    let isPrivacyMode: Bool

    private let weekdayLabels = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    private var daysInMonthGrid: [Date?] {
        var cal = Calendar.current
        cal.firstWeekday = 2 // Thứ 2
        let comps = cal.dateComponents([.year, .month], from: referenceMonth)
        guard let firstOfMonth = cal.date(from: comps),
              let range = cal.range(of: .day, in: .month, for: firstOfMonth) else {
            return []
        }

        let weekday = cal.component(.weekday, from: firstOfMonth)
        let leadingEmpty = (weekday + 5) % 7 // 0 for Mon ... 6 for Sun

        var result: [Date?] = Array(repeating: nil, count: leadingEmpty)
        for day in range {
            if let date = cal.date(byAdding: .day, value: day - 1, to: firstOfMonth) {
                result.append(date)
            }
        }
        return result
    }

    private func expenseTotal(on day: Date) -> Decimal {
        transactions
            .filter { $0.type == .expense && Calendar.current.isDate($0.date, inSameDayAs: day) }
            .reduce(Decimal.zero) { $0 + $1.normalizedAmount }
    }

    var body: some View {
        AppCard(padding: AppSpacing.sm) {
            VStack(spacing: AppSpacing.xs) {
                LazyVGrid(columns: columns, spacing: 4) {
                    ForEach(weekdayLabels, id: \.self) { label in
                        Text(label)
                            .font(AppTypography.micro)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }

                LazyVGrid(columns: columns, spacing: 6) {
                    ForEach(Array(daysInMonthGrid.enumerated()), id: \.offset) { _, date in
                        if let date {
                            let spent = expenseTotal(on: date)
                            let isSelected = selectedDay.map { Calendar.current.isDate($0, inSameDayAs: date) } ?? false
                            let isToday = Calendar.current.isDateInToday(date)

                            Button {
                                HapticManager.selection()
                                if isSelected {
                                    selectedDay = nil
                                } else {
                                    selectedDay = date
                                }
                            } label: {
                                VStack(spacing: 2) {
                                    Text("\(Calendar.current.component(.day, from: date))")
                                        .font(AppTypography.caption)
                                        .monospacedDigit()
                                        .foregroundStyle(isSelected ? .white : (isToday ? AppColors.brandPrimary : AppColors.textPrimary))

                                    if spent > 0 {
                                        Text(isPrivacyMode ? "••" : CurrencyFormatter.formatCompactVND(spent))
                                            .font(.system(size: 9, weight: .medium))
                                            .monospacedDigit()
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.6)
                                            .foregroundStyle(isSelected ? .white.opacity(0.9) : AppColors.expense)
                                    } else {
                                        Text(" ")
                                            .font(.system(size: 9))
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 40)
                                .background(
                                    isSelected
                                        ? AppColors.brandPrimary
                                        : (spent > 0 ? AppColors.expense.opacity(0.08) : Color.clear)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        } else {
                            Color.clear.frame(height: 40)
                        }
                    }
                }
            }
        }
    }
}
