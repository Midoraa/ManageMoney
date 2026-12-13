import SwiftUI

struct CalendarHeatmapView: View {
    let referenceMonth: Date
    let transactions: [Transaction]
    @Binding var selectedDay: Date?
    @Binding var isCollapsed: Bool
    let isPrivacyMode: Bool

    private let weekdayLabels = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]

    private var mondayCalendar: Calendar {
        var cal = Calendar.current
        cal.firstWeekday = 2 // Thứ 2
        return cal
    }

    private var daysInMonthGrid: [Date?] {
        let cal = mondayCalendar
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
        // Pad trailing empty cells so every week row has exactly 7 columns
        let remainder = result.count % 7
        if remainder != 0 {
            result.append(contentsOf: Array(repeating: nil, count: 7 - remainder))
        }
        return result
    }

    /// 7 ngày (T2–CN) của tuần chứa ngày đang chọn (hoặc hôm nay / đầu tháng) khi thu gọn 1 dòng
    private var collapsedWeekDates: [Date?] {
        let cal = mondayCalendar
        let anchor: Date
        if let selectedDay {
            anchor = selectedDay
        } else if cal.isDate(.now, equalTo: referenceMonth, toGranularity: .month) {
            anchor = .now
        } else {
            let comps = cal.dateComponents([.year, .month], from: referenceMonth)
            anchor = cal.date(from: comps) ?? referenceMonth
        }

        let startOfDay = cal.startOfDay(for: anchor)
        let weekday = cal.component(.weekday, from: startOfDay)
        let offsetFromMonday = (weekday + 5) % 7
        guard let monday = cal.date(byAdding: .day, value: -offsetFromMonday, to: startOfDay) else {
            return []
        }
        return (0..<7).map { cal.date(byAdding: .day, value: $0, to: monday) }
    }

    /// Chia thành các hàng tuần cố định (7 cột/hàng) để tránh lỗi tính sai chiều cao của LazyVGrid trong List
    private var weekRows: [[Date?]] {
        let flat = isCollapsed ? collapsedWeekDates : daysInMonthGrid
        return stride(from: 0, to: flat.count, by: 7).map { start in
            Array(flat[start..<min(start + 7, flat.count)])
        }
    }

    private func expenseTotal(on day: Date) -> Decimal {
        transactions
            .filter { $0.type == .expense && Calendar.current.isDate($0.date, inSameDayAs: day) }
            .reduce(Decimal.zero) { $0 + $1.normalizedAmount }
    }

    var body: some View {
        AppCard(padding: AppSpacing.sm) {
            VStack(spacing: 6) {
                // Header thứ trong tuần
                HStack(spacing: 4) {
                    ForEach(weekdayLabels, id: \.self) { label in
                        Text(label)
                            .font(AppTypography.micro)
                            .foregroundStyle(AppColors.textTertiary)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.bottom, 2)

                // Các hàng ngày (non-lazy VStack + HStack → chiều cao luôn chính xác 100%)
                VStack(spacing: 4) {
                    ForEach(Array(weekRows.enumerated()), id: \.offset) { _, row in
                        HStack(spacing: 4) {
                            ForEach(Array(row.enumerated()), id: \.offset) { _, date in
                                if let date {
                                    dayCell(for: date)
                                } else {
                                    Color.clear
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 38)
                                }
                            }
                        }
                    }
                }

                // Thanh kéo thu gọn 1 dòng / mở rộng lịch tháng
                Button {
                    toggleCollapse()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: isCollapsed ? "chevron.down" : "chevron.up")
                            .font(.system(size: 11, weight: .semibold))
                        Text(isCollapsed ? "Mở lịch tháng" : "Thu gọn 1 dòng")
                            .font(AppTypography.micro)
                    }
                    .foregroundStyle(AppColors.textTertiary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 22)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .gesture(
            DragGesture(minimumDistance: 20, coordinateSpace: .local)
                .onEnded { value in
                    guard abs(value.translation.height) > abs(value.translation.width) else { return }
                    if value.translation.height < -24 && !isCollapsed {
                        toggleCollapse()
                    } else if value.translation.height > 24 && isCollapsed {
                        toggleCollapse()
                    }
                }
        )
    }

    private func dayCell(for date: Date) -> some View {
        let cal = mondayCalendar
        let inCurrentMonth = cal.isDate(date, equalTo: referenceMonth, toGranularity: .month)
        let spent = expenseTotal(on: date)
        let isSelected = selectedDay.map { cal.isDate($0, inSameDayAs: date) } ?? false
        let isToday = cal.isDateInToday(date)

        return Button {
            HapticManager.selection()
            if isSelected {
                selectedDay = nil
            } else {
                selectedDay = date
            }
        } label: {
            VStack(spacing: 1) {
                Text("\(cal.component(.day, from: date))")
                    .font(AppTypography.caption)
                    .monospacedDigit()
                    .foregroundStyle(
                        isSelected
                            ? .white
                            : (isToday ? AppColors.brandPrimary : AppColors.textPrimary)
                    )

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
            .frame(height: 38)
            .background(
                isSelected
                    ? AppColors.brandPrimary
                    : (spent > 0 ? AppColors.expense.opacity(0.08) : Color.clear)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .opacity(inCurrentMonth ? 1.0 : 0.35)
        }
        .buttonStyle(.plain)
    }

    private func toggleCollapse() {
        HapticManager.selection()
        withAnimation(AppAnimation.sheetSpring) {
            isCollapsed.toggle()
        }
    }
}
