import SwiftData
import SwiftUI

struct TransactionsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    @Query(sort: \Transaction.date, order: .reverse) private var allTransactions: [Transaction]
    @Query(sort: \Wallet.sortOrder) private var wallets: [Wallet]
    @Query(sort: \Category.sortOrder) private var categories: [Category]
    @Query(sort: \Tag.name) private var tags: [Tag]

    @State private var selectedMonthDate: Date = .now
    @State private var isCalendarMode: Bool = false
    @State private var isCalendarCollapsed: Bool = false
    @State private var selectedCalendarDay: Date? = nil

    @State private var searchText: String = ""
    @State private var showFilterSheet: Bool = false
    @State private var filterType: TransactionType? = nil
    @State private var filterWalletId: UUID? = nil
    @State private var filterCategoryId: UUID? = nil
    @State private var filterTagId: UUID? = nil
    @State private var filterReceiptOnly: Bool = false

    @State private var editingTransaction: Transaction? = nil

    private var activeInterval: DateInterval {
        FinanceCalculator.cycleDateInterval(for: selectedMonthDate, cycleStartDay: appState.cycleStartDay)
    }

    private var hasActiveFilter: Bool {
        filterType != nil || filterWalletId != nil || filterCategoryId != nil || filterTagId != nil || filterReceiptOnly || !searchText.isEmpty
    }

    private var filteredTransactions: [Transaction] {
        allTransactions.filter { tx in
            guard tx.date >= activeInterval.start && tx.date < activeInterval.end else { return false }

            if let day = selectedCalendarDay, isCalendarMode {
                guard Calendar.current.isDate(tx.date, inSameDayAs: day) else { return false }
            }
            if let filterType, tx.type != filterType { return false }
            if let filterWalletId, tx.wallet?.id != filterWalletId && tx.toWallet?.id != filterWalletId { return false }
            if let filterCategoryId, tx.category?.id != filterCategoryId { return false }
            if let filterTagId, !(tx.tags ?? []).contains(where: { $0.id == filterTagId }) { return false }
            if filterReceiptOnly, tx.receiptImageData == nil { return false }

            if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let q = searchText.lowercased()
                let matchNote = tx.note?.lowercased().contains(q) ?? false
                let matchCat = tx.category?.name.lowercased().contains(q) ?? false
                let matchWallet = tx.wallet?.name.lowercased().contains(q) ?? false
                let matchTag = (tx.tags ?? []).contains(where: { $0.name.lowercased().contains(q) })
                return matchNote || matchCat || matchWallet || matchTag
            }
            return true
        }
    }

    private var groupedByDay: [(day: Date, items: [Transaction])] {
        let cal = Calendar.current
        let dict = Dictionary(grouping: filteredTransactions) { cal.startOfDay(for: $0.date) }
        return dict.keys.sorted(by: >).map { ($0, dict[$0] ?? []) }
    }

    private var filteredSummary: (income: Decimal, expense: Decimal, net: Decimal) {
        var inc: Decimal = 0
        var exp: Decimal = 0
        for tx in filteredTransactions {
            if tx.type == .income { inc += tx.normalizedAmount }
            if tx.type == .expense { exp += tx.normalizedAmount }
        }
        return (inc, exp, inc - exp)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                monthNavigatorBar
                summaryStrip

                if groupedByDay.isEmpty {
                    ScrollView {
                        VStack(spacing: AppSpacing.sm) {
                            if isCalendarMode {
                                CalendarHeatmapView(
                                    referenceMonth: selectedMonthDate,
                                    transactions: allTransactions.filter { $0.date >= activeInterval.start && $0.date < activeInterval.end },
                                    selectedDay: $selectedCalendarDay,
                                    isCollapsed: $isCalendarCollapsed,
                                    isPrivacyMode: appState.isPrivacyMode
                                )
                                .padding(.horizontal, AppSpacing.md)
                            }

                            EmptyStateView(
                                icon: hasActiveFilter ? "magnifyingglass" : "doc.text",
                                title: hasActiveFilter ? "Không tìm thấy giao dịch" : "Chưa có giao dịch kỳ này",
                                subtitle: hasActiveFilter ? "Thử thay đổi bộ lọc hoặc từ khóa tìm kiếm." : "Mọi khoản thu chi trong tháng sẽ hiển thị gọn gàng tại đây.",
                                buttonTitle: hasActiveFilter ? "Xóa bộ lọc" : "Ghi giao dịch mới"
                            ) {
                                if hasActiveFilter {
                                    clearFilters()
                                } else {
                                    appState.showingQuickEntry = true
                                }
                            }
                        }
                    }
                } else {
                    List {
                        if isCalendarMode {
                            Section {
                                CalendarHeatmapView(
                                    referenceMonth: selectedMonthDate,
                                    transactions: allTransactions.filter { $0.date >= activeInterval.start && $0.date < activeInterval.end },
                                    selectedDay: $selectedCalendarDay,
                                    isCollapsed: $isCalendarCollapsed,
                                    isPrivacyMode: appState.isPrivacyMode
                                )
                                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                                .listRowBackground(Color.clear)
                            }
                        }

                        ForEach(groupedByDay, id: \.day) { group in
                            Section {
                                ForEach(group.items) { tx in
                                    Button {
                                        HapticManager.selection()
                                        editingTransaction = tx
                                    } label: {
                                        TransactionRowView(
                                            transaction: tx,
                                            isPrivacyMode: appState.isPrivacyMode
                                        )
                                    }
                                    .buttonStyle(.plain)
                                    .listRowInsets(EdgeInsets(top: 2, leading: AppSpacing.md, bottom: 2, trailing: AppSpacing.md))
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button(role: .destructive) {
                                            deleteWithUndo(tx)
                                        } label: {
                                            Label("Xóa", systemImage: "trash")
                                        }
                                        Button {
                                            duplicateTransaction(tx)
                                        } label: {
                                            Label("Nhân bản", systemImage: "doc.on.doc")
                                        }
                                        .tint(AppColors.brandPrimary)
                                    }
                                    .swipeActions(edge: .leading) {
                                        Button {
                                            editingTransaction = tx
                                        } label: {
                                            Label("Sửa", systemImage: "pencil")
                                        }
                                        .tint(AppColors.warning)
                                    }
                                    .contextMenu {
                                        Button { editingTransaction = tx } label: { Label("Chỉnh sửa", systemImage: "pencil") }
                                        Button { duplicateTransaction(tx) } label: { Label("Nhân bản cho hôm nay", systemImage: "doc.on.doc") }
                                        Button(role: .destructive) { deleteWithUndo(tx) } label: { Label("Xóa giao dịch", systemImage: "trash") }
                                    }
                                }
                            } header: {
                                daySectionHeader(day: group.day, items: group.items)
                            }
                        }
                        Color.clear.frame(height: 80).listRowBackground(Color.clear)
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                    .background(Color.clear)
                }
            }
            .background(LiquidBackdropView())
            .navigationTitle("Sổ thu chi")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Tìm ghi chú, danh mục, ví, #thẻ...")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        HapticManager.selection()
                        withAnimation(AppAnimation.quickSpring) {
                            isCalendarMode.toggle()
                            if !isCalendarMode { selectedCalendarDay = nil }
                        }
                    } label: {
                        Image(systemName: isCalendarMode ? "list.bullet" : "calendar")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(isCalendarMode ? AppColors.brandPrimary : AppColors.textPrimary)
                    }
                    .accessibilityLabel("Chuyển chế độ Lịch / Danh sách")

                    Button {
                        HapticManager.selection()
                        showFilterSheet = true
                    } label: {
                        Image(systemName: hasActiveFilter ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(hasActiveFilter ? AppColors.brandPrimary : AppColors.textPrimary)
                    }
                    .accessibilityLabel("Lọc giao dịch")
                }
            }
            .sheet(item: $editingTransaction) { tx in
                QuickEntrySheet(editingTransaction: tx)
                    .fullBottomSheet()
            }
            .sheet(isPresented: $showFilterSheet) {
                TransactionFilterSheet(
                    wallets: wallets,
                    categories: categories,
                    tags: tags,
                    filterType: $filterType,
                    filterWalletId: $filterWalletId,
                    filterCategoryId: $filterCategoryId,
                    filterTagId: $filterTagId,
                    filterReceiptOnly: $filterReceiptOnly,
                    onReset: clearFilters
                )
                .compactBottomSheet()
            }
        }
    }

    // MARK: - Subviews

    private var monthNavigatorBar: some View {
        HStack {
            Button {
                HapticManager.selection()
                selectedMonthDate = Calendar.current.date(byAdding: .month, value: -1, to: selectedMonthDate) ?? selectedMonthDate
                selectedCalendarDay = nil
            } label: {
                Image(systemName: "chevron.left")
                    .frame(width: 44, height: 36)
                    .contentShape(Rectangle())
            }

            Spacer()

            Text(monthTitle(selectedMonthDate))
                .font(AppTypography.sectionTitle)
                .foregroundStyle(AppColors.textPrimary)

            Spacer()

            Button {
                HapticManager.selection()
                selectedMonthDate = Calendar.current.date(byAdding: .month, value: 1, to: selectedMonthDate) ?? selectedMonthDate
                selectedCalendarDay = nil
            } label: {
                Image(systemName: "chevron.right")
                    .frame(width: 44, height: 36)
                    .contentShape(Rectangle())
            }
        }
        .padding(.horizontal, AppSpacing.sm)
        .padding(.vertical, AppSpacing.xxs)
        .background(Color.clear)
    }

    private var summaryStrip: some View {
        HStack(spacing: AppSpacing.xs) {
            summaryPill(title: "Thu", amount: filteredSummary.income, color: AppColors.income, signed: true)
            summaryPill(title: "Chi", amount: filteredSummary.expense, color: AppColors.expense, forceNegative: true)
            summaryPill(title: "Còn lại", amount: filteredSummary.net, color: AppColors.textPrimary, signed: true)
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.bottom, AppSpacing.xs)
    }

    private func summaryPill(title: String, amount: Decimal, color: Color, signed: Bool = false, forceNegative: Bool = false) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(AppTypography.micro)
                .foregroundStyle(AppColors.textSecondary)
            MoneyText(
                amount: amount,
                signed: signed,
                forceNegative: forceNegative,
                compact: true,
                isPrivate: appState.isPrivacyMode,
                font: AppTypography.caption,
                color: color
            )
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .liquidGlass(cornerRadius: AppRadius.miniCard, material: .ultraThinMaterial, showShadow: false)
    }

    private func daySectionHeader(day: Date, items: [Transaction]) -> some View {
        let dayExpense = items.filter { $0.type == .expense }.reduce(Decimal.zero) { $0 + $1.normalizedAmount }
        let dayIncome = items.filter { $0.type == .income }.reduce(Decimal.zero) { $0 + $1.normalizedAmount }
        let net = dayIncome - dayExpense

        return HStack {
            Text(formattedDayHeader(day))
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
                .textCase(nil)
            Spacer()
            MoneyText(
                amount: net,
                signed: true,
                isPrivate: appState.isPrivacyMode,
                font: AppTypography.caption,
                color: net >= 0 ? AppColors.income : AppColors.textSecondary
            )
        }
    }

    // MARK: - Actions

    private func duplicateTransaction(_ tx: Transaction) {
        let copy = Transaction(
            type: tx.type,
            amount: tx.amount,
            exchangeRate: tx.exchangeRate,
            date: .now,
            note: tx.note,
            wallet: tx.wallet,
            toWallet: tx.toWallet,
            category: tx.category,
            tags: tx.tags ?? []
        )
        modelContext.insert(copy)
        try? modelContext.save()
        HapticManager.success()
    }

    private func deleteWithUndo(_ tx: Transaction) {
        let snapshot = DeletedTransactionSnapshot(
            type: tx.type,
            amount: tx.amount,
            exchangeRate: tx.exchangeRate,
            date: tx.date,
            note: tx.note,
            wallet: tx.wallet,
            toWallet: tx.toWallet,
            category: tx.category,
            tags: tx.tags ?? [],
            receiptImageData: tx.receiptImageData
        )
        modelContext.delete(tx)
        try? modelContext.save()
        HapticManager.mediumImpact()
        appState.showUndoToast(message: "Đã xóa giao dịch", snapshot: snapshot)
    }

    private func clearFilters() {
        searchText = ""
        filterType = nil
        filterWalletId = nil
        filterCategoryId = nil
        filterTagId = nil
        filterReceiptOnly = false
    }

    private func monthTitle(_ date: Date) -> String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "vi_VN")
        df.dateFormat = "'Tháng' MM / yyyy"
        return df.string(from: date)
    }

    private func formattedDayHeader(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "Hôm nay" }
        if cal.isDateInYesterday(date) { return "Hôm qua" }
        let df = DateFormatter()
        df.locale = Locale(identifier: "vi_VN")
        df.dateFormat = "EEEE, dd/MM"
        return df.string(from: date).capitalized
    }
}

// MARK: - Advanced Filter Sheet

private struct TransactionFilterSheet: View {
    @Environment(\.dismiss) private var dismiss

    let wallets: [Wallet]
    let categories: [Category]
    let tags: [Tag]

    @Binding var filterType: TransactionType?
    @Binding var filterWalletId: UUID?
    @Binding var filterCategoryId: UUID?
    @Binding var filterTagId: UUID?
    @Binding var filterReceiptOnly: Bool
    let onReset: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Loại giao dịch") {
                    Picker("Loại", selection: $filterType) {
                        Text("Tất cả").tag(TransactionType?.none)
                        ForEach(TransactionType.allCases) { type in
                            Text(type.displayName).tag(TransactionType?.some(type))
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Ví & Danh mục") {
                    Picker("Ví", selection: $filterWalletId) {
                        Text("Tất cả ví").tag(UUID?.none)
                        ForEach(wallets.filter { !$0.isArchived }) { w in
                            Text(w.name).tag(UUID?.some(w.id))
                        }
                    }

                    Picker("Danh mục", selection: $filterCategoryId) {
                        Text("Tất cả danh mục").tag(UUID?.none)
                        ForEach(categories.filter { !$0.isArchived }) { c in
                            Text(c.name).tag(UUID?.some(c.id))
                        }
                    }

                    if !tags.isEmpty {
                        Picker("Thẻ (Tag)", selection: $filterTagId) {
                            Text("Tất cả thẻ").tag(UUID?.none)
                            ForEach(tags) { t in
                                Text("#\(t.name)").tag(UUID?.some(t.id))
                            }
                        }
                    }
                }

                Section("Khác") {
                    Toggle("Chỉ hiện giao dịch có ảnh hóa đơn", isOn: $filterReceiptOnly)
                }
            }
            .navigationTitle("Lọc nâng cao")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đặt lại") {
                        onReset()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Áp dụng") { dismiss() }
                }
            }
        }
    }
}
