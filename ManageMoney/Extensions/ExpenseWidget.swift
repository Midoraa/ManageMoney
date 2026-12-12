import SwiftUI
import WidgetKit

/// Mẫu WidgetKit Small & Medium (cần thêm Widget Extension Target trong Xcode để kích hoạt)
struct ExpenseWidgetEntry: TimelineEntry {
    let date: Date
    let remainingToday: Decimal
    let spentMonth: Decimal
    let budgetLimit: Decimal
}

struct ExpenseWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> ExpenseWidgetEntry {
        ExpenseWidgetEntry(date: .now, remainingToday: 255_000, spentMonth: 3_150_000, budgetLimit: 8_000_000)
    }

    func getSnapshot(in context: Context, completion: @escaping (ExpenseWidgetEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ExpenseWidgetEntry>) -> Void) {
        let entry = placeholder(in: context)
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 1, to: .now) ?? .now
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
}

struct ExpenseWidgetView: View {
    let entry: ExpenseWidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("An toàn hôm nay")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
            }

            Text(CurrencyFormatter.format(entry.remainingToday, compact: true))
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Spacer()

            let ratio = entry.budgetLimit > 0
                ? NSDecimalNumber(decimal: entry.spentMonth / entry.budgetLimit).doubleValue
                : 0
            ProgressView(value: min(ratio, 1.0))
                .tint(ratio >= 1.0 ? .red : (ratio >= 0.8 ? .orange : .green))

            Text("Đã tiêu \(Int(ratio * 100))% ngân sách")
                .font(.caption2)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .widgetURL(URL(string: "managemoney://quick-add"))
    }
}
