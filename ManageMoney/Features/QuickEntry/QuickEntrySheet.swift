import PhotosUI
import SwiftData
import SwiftUI

struct QuickEntrySheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(AppState.self) private var appState

    @Query(sort: \Wallet.sortOrder) private var allWallets: [Wallet]
    @Query(sort: \Category.sortOrder) private var allCategories: [Category]
    @Query(sort: \Tag.name) private var allTags: [Tag]
    @Query private var allBudgets: [Budget]
    @Query private var allTransactions: [Transaction]

    var editingTransaction: Transaction? = nil

    @State private var txType: TransactionType = .expense
    @State private var calc = CalculatorEngine()
    @State private var selectedWallet: Wallet?
    @State private var selectedToWallet: Wallet?
    @State private var selectedCategory: Category?
    @State private var date: Date = .now
    @State private var note: String = ""
    @State private var selectedTags: Set<UUID> = []
    @State private var receiptData: Data? = nil
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var isScanningOCR: Bool = false

    @State private var showDatePickerSheet = false
    @State private var showNoteEditor = false
    @State private var showTagSheet = false
    @State private var errorMessage: String? = nil
    @State private var shakeTrigger: CGFloat = 0

    private var activeWallets: [Wallet] {
        allWallets.filter { !$0.isArchived }
    }

    private var smartCategories: [Category] {
        FinanceCalculator.smartSortedCategories(allCategories, type: txType)
    }

    private var quickNoteSuggestions: [String] {
        guard let catName = selectedCategory?.name.lowercased() else {
            return ["Cà phê sáng", "Ăn trưa", "Gửi xe", "Đổ xăng"]
        }
        if catName.contains("cà phê") { return ["Cà phê sữa", "Trà sữa", "Bạc xỉu", "Matcha"] }
        if catName.contains("ăn") { return ["Ăn sáng", "Cơm trưa", "Ăn tối", "Đi chợ"] }
        if catName.contains("di chuyển") { return ["Đổ xăng", "Gửi xe", "Grab", "Rửa xe"] }
        if catName.contains("hóa đơn") { return ["Tiền điện", "Tiền nước", "Internet", "4G"] }
        return ["Chi tiêu nhanh", "Thanh toán", "Mua đồ"]
    }

    var body: some View {
        AdaptiveReader { metrics in
            if metrics.isExpanded {
                // Bố cục 2 nửa trái/phải khi mở màn hình gập: Trái = Nhập thông tin, Phải = Bàn phím số & Lưu (thuận 2 ngón cái, tránh nếp gấp giữa)
                VStack(spacing: 0) {
                    topHeaderBar
                    Divider().overlay(AppColors.borderSubtle)

                    HStack(alignment: .top, spacing: 0) {
                        ScrollView(.vertical, showsIndicators: false) {
                            VStack(spacing: AppSpacing.sm) {
                                amountDisplaySection
                                if txType == .transfer {
                                    transferWalletSection
                                } else {
                                    categoryGridSection
                                }
                                quickToolbarSection
                                if let errorMessage {
                                    Text(errorMessage)
                                        .font(AppTypography.caption)
                                        .foregroundStyle(AppColors.expense)
                                        .padding(.vertical, AppSpacing.xxs)
                                        .transition(.opacity)
                                }
                            }
                            .padding(.vertical, AppSpacing.sm)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        Divider().overlay(AppColors.borderSubtle)

                        VStack {
                            Spacer(minLength: 0)
                            numpadSection
                        }
                        .frame(width: min(max(metrics.width * 0.44, 320), 420))
                    }
                }
            } else {
                // Bố cục 1 cột dọc + bàn phím số sticky đáy khi gập gọn
                VStack(spacing: 0) {
                    topHeaderBar

                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 0) {
                            amountDisplaySection
                            if txType == .transfer {
                                transferWalletSection
                            } else {
                                categoryGridSection
                            }
                            quickToolbarSection
                            if let errorMessage {
                                Text(errorMessage)
                                    .font(AppTypography.caption)
                                    .foregroundStyle(AppColors.expense)
                                    .padding(.top, AppSpacing.xxs)
                                    .padding(.bottom, AppSpacing.xs)
                                    .transition(.opacity)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    numpadSection
                }
            }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .onAppear(perform: configureInitialState)
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            Task { await handleSelectedPhoto(newItem) }
        }
        .sheet(isPresented: $showDatePickerSheet) {
            DateSelectionSheet(date: $date)
                .compactBottomSheet()
        }
        .sheet(isPresented: $showTagSheet) {
            TagPickerSheet(selectedTagIDs: $selectedTags)
                .compactBottomSheet()
        }
        .alert("Ghi chú giao dịch", isPresented: $showNoteEditor) {
            TextField("Nhập ghi chú...", text: $note)
            Button("Xong", role: .cancel) {}
        }
    }

    // MARK: - 1. Top Header & Segmented Type

    private var topHeaderBar: some View {
        HStack(spacing: AppSpacing.sm) {
            Button {
                HapticManager.selection()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColors.textSecondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }

            Picker(appState.t("Loại giao dịch", en: "Transaction Type"), selection: $txType) {
                ForEach(TransactionType.allCases) { type in
                    Text(type.displayName(for: appState.language)).tag(type)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: txType) { _, newType in
                HapticManager.selection()
                if newType != .transfer {
                    selectedCategory = FinanceCalculator.smartSortedCategories(allCategories, type: newType).first
                }
            }

            Spacer().frame(width: 12)
        }
        .padding(.horizontal, AppSpacing.sm)
        .padding(.top, AppSpacing.sm)
    }

    // MARK: - 2. Hero Amount & Wallet Pill

    private var amountDisplaySection: some View {
        VStack(spacing: AppSpacing.xs) {
            if let preview = calc.expressionPreview {
                Text(preview)
                    .font(AppTypography.subhead)
                    .monospacedDigit()
                    .foregroundStyle(AppColors.textSecondary)
            }

            Text(
                CurrencyFormatter.format(
                    calc.currentDecimal,
                    currencyCode: selectedWallet?.currencyCode ?? "VND"
                )
            )
            .font(AppTypography.heroAmount)
            .monospacedDigit()
            .foregroundStyle(amountColor)
            .lineLimit(1)
            .minimumScaleFactor(0.65)
            .contentTransition(.numericText())
            .modifier(ShakeEffect(animatableData: shakeTrigger))
            .padding(.horizontal, AppSpacing.md)

            if txType != .transfer {
                Menu {
                    ForEach(activeWallets) { wallet in
                        Button {
                            HapticManager.selection()
                            selectedWallet = wallet
                        } label: {
                            Label(wallet.name, systemImage: wallet.iconName)
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: selectedWallet?.iconName ?? "wallet.pass.fill")
                            .font(.system(size: 13, weight: .medium))
                        Text("Ví: \(selectedWallet?.name ?? "Chọn ví")")
                            .font(AppTypography.caption)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(AppColors.textPrimary)
                    .padding(.horizontal, AppSpacing.sm)
                    .padding(.vertical, 7)
                    .liquidGlassCapsule(material: .thinMaterial, showShadow: false)
                }
                .frame(minHeight: 36)
            }
        }
        .padding(.vertical, AppSpacing.sm)
    }

    private var amountColor: Color {
        switch txType {
        case .expense: return AppColors.textPrimary
        case .income: return AppColors.income
        case .transfer: return AppColors.transfer
        }
    }

    // MARK: - 3. Category 2-Row Grid (Thumb-Friendly)

    private var categoryGridSection: some View {
        let rows = [
            GridItem(.fixed(76), spacing: AppSpacing.xs),
            GridItem(.fixed(76), spacing: AppSpacing.xs)
        ]

        return ScrollView(.horizontal, showsIndicators: false) {
            LazyHGrid(rows: rows, spacing: AppSpacing.sm) {
                ForEach(smartCategories) { category in
                    let isSelected = selectedCategory?.id == category.id
                    Button {
                        HapticManager.selection()
                        selectedCategory = category
                        errorMessage = nil
                        if appState.autoSaveOnCategoryTap && calc.currentDecimal > 0 && !calc.hasPendingExpression && editingTransaction == nil {
                            saveTransaction()
                        }
                    } label: {
                        VStack(spacing: AppSpacing.xxs) {
                            CategoryIconBadge(
                                iconName: category.iconName,
                                colorHex: category.colorHex,
                                diameter: 42,
                                iconSize: 21,
                                tintColor: colorScheme == .dark
                                    ? (isSelected ? AppColors.brandPrimary : AppColors.textPrimary)
                                    : nil
                            )
                            .overlay {
                                if colorScheme == .light && isSelected {
                                    Circle()
                                        .strokeBorder(AppColors.brandPrimary, lineWidth: 2)
                                }
                            }
                            Text(category.name)
                                .font(isSelected ? AppTypography.caption.weight(.semibold) : AppTypography.caption)
                                .foregroundStyle(isSelected ? AppColors.brandPrimary : AppColors.textSecondary)
                                .lineLimit(1)
                        }
                        .frame(width: 68)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, AppSpacing.md)
        }
        .scrollClipDisabled()
        .frame(height: 162)
    }

    // MARK: - 3b. Transfer Wallets Picker

    private var transferWalletSection: some View {
        HStack(spacing: AppSpacing.sm) {
            walletTransferBox(title: "Từ ví", wallet: $selectedWallet)
            Image(systemName: "arrow.right.circle.fill")
                .font(.system(size: 24))
                .foregroundStyle(AppColors.transfer)
            walletTransferBox(title: "Đến ví", wallet: $selectedToWallet)
        }
        .padding(.horizontal, AppSpacing.md)
        .frame(height: 162)
    }

    private func walletTransferBox(title: String, wallet: Binding<Wallet?>) -> some View {
        Menu {
            ForEach(activeWallets) { item in
                Button {
                    HapticManager.selection()
                    wallet.wrappedValue = item
                } label: {
                    Label(item.name, systemImage: item.iconName)
                }
            }
        } label: {
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text(title)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
                HStack(spacing: 6) {
                    Image(systemName: wallet.wrappedValue?.iconName ?? "wallet.pass")
                        .foregroundStyle(AppColors.transfer)
                    Text(wallet.wrappedValue?.name ?? "Chọn ví")
                        .font(AppTypography.bodyBold)
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(AppSpacing.md)
            .appleCardSurface(cornerRadius: AppRadius.card)
        }
    }

    // MARK: - 4. Quick Toolbar & Note Chips

    private var quickToolbarSection: some View {
        VStack(spacing: AppSpacing.xs) {
            ScrollView(.horizontal, showsIndicators: false) {
                AppleGlassGroup(spacing: AppSpacing.xs) {
                    HStack(spacing: AppSpacing.xs) {
                        // Date chip
                        Button {
                            HapticManager.selection()
                            showDatePickerSheet = true
                        } label: {
                            Label(shortDateLabel(date), systemImage: "calendar")
                                .font(AppTypography.caption)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .foregroundStyle(AppColors.textPrimary)
                                .liquidGlassCapsule(material: .ultraThinMaterial, showShadow: false)
                        }
                        .buttonStyle(.plain)

                        // Note chip
                        Button {
                            HapticManager.selection()
                            showNoteEditor = true
                        } label: {
                            Label(note.isEmpty ? "Ghi chú..." : note, systemImage: "pencil")
                                .font(AppTypography.caption)
                                .lineLimit(1)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .foregroundStyle(note.isEmpty ? AppColors.textSecondary : AppColors.brandPrimary)
                                .liquidGlassCapsule(
                                    material: .ultraThinMaterial,
                                    tint: note.isEmpty ? nil : AppColors.brandPrimary,
                                    showShadow: false
                                )
                        }
                        .buttonStyle(.plain)

                        // Tag chip
                        Button {
                            HapticManager.selection()
                            showTagSheet = true
                        } label: {
                            Label(
                                selectedTags.isEmpty ? "Thẻ" : "\(selectedTags.count) thẻ",
                                systemImage: "tag"
                            )
                            .font(AppTypography.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .foregroundStyle(selectedTags.isEmpty ? AppColors.textSecondary : AppColors.brandPrimary)
                            .liquidGlassCapsule(
                                material: .ultraThinMaterial,
                                tint: selectedTags.isEmpty ? nil : AppColors.brandPrimary,
                                showShadow: false
                            )
                        }
                        .buttonStyle(.plain)

                        // Receipt Photo + OCR Picker
                        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                            HStack(spacing: 4) {
                                if isScanningOCR {
                                    ProgressView().controlSize(.mini)
                                } else {
                                    Image(systemName: receiptData == nil ? "camera" : "checkmark.circle.fill")
                                }
                                Text(receiptData == nil ? "Hóa đơn" : "Đã đính kèm")
                            }
                            .font(AppTypography.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .foregroundStyle(receiptData == nil ? AppColors.textSecondary : AppColors.brandPrimary)
                            .liquidGlassCapsule(
                                material: .ultraThinMaterial,
                                tint: receiptData == nil ? nil : AppColors.brandPrimary,
                                showShadow: false
                            )
                        }
                    }
                }
                .padding(.horizontal, AppSpacing.md)
                .padding(.vertical, 2)
            }
            .scrollClipDisabled()

            // Smart note chips
            if txType != .transfer {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: AppSpacing.xs) {
                        ForEach(quickNoteSuggestions, id: \.self) { suggestion in
                            Button {
                                HapticManager.selection()
                                note = suggestion
                            } label: {
                                Text(suggestion)
                                    .font(AppTypography.caption)
                                    .foregroundStyle(note == suggestion ? AppColors.brandPrimary : AppColors.textSecondary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(note == suggestion ? AppColors.brandPrimarySoft : AppColors.bgSurface)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, AppSpacing.md)
                }
                .scrollClipDisabled()
            }
        }
        .padding(.vertical, AppSpacing.xs)
    }

    // MARK: - 5. Sticky Calculator Numpad & Save CTA (§6.5)

    private var numpadSection: some View {
        VStack(spacing: AppSpacing.xs) {
            numpadRow([.digit("7"), .digit("8"), .digit("9"), .op(.divide)])
            numpadRow([.digit("4"), .digit("5"), .digit("6"), .op(.multiply)])
            numpadRow([.digit("1"), .digit("2"), .digit("3"), .op(.subtract)])
            numpadRow([.tripleZero, .digit("0"), .backspace, .op(.add)])

            Button {
                if calc.hasPendingExpression {
                    HapticManager.selection()
                    calc.evaluate()
                } else {
                    saveTransaction()
                }
            } label: {
                HStack(spacing: AppSpacing.xs) {
                    Image(systemName: calc.hasPendingExpression ? "equal" : "checkmark")
                        .font(.system(size: 16, weight: .bold))
                    Text(
                        calc.hasPendingExpression
                            ? appState.t("TÍNH KẾT QUẢ", en: "CALCULATE")
                            : (editingTransaction == nil
                               ? appState.t("LƯU GIAO DỊCH", en: "SAVE TRANSACTION")
                               : appState.t("CẬP NHẬT", en: "UPDATE"))
                    )
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.top, AppSpacing.xxs)
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.top, AppSpacing.sm)
        .padding(.bottom, AppSpacing.sm)
        .background(
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(AppColors.borderSubtle)
                        .frame(height: 0.5)
                }
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private enum NumpadKey: Hashable {
        case digit(String)
        case tripleZero
        case backspace
        case op(CalculatorEngine.Operator)

        var label: String {
            switch self {
            case .digit(let d): return d
            case .tripleZero: return "000"
            case .backspace: return ""
            case .op(let o): return o.rawValue
            }
        }

        var sfSymbol: String? {
            switch self {
            case .backspace: return "delete.left"
            case .op(.add): return "plus"
            case .op(.subtract): return "minus"
            case .op(.multiply): return "multiply"
            case .op(.divide): return "divide"
            default: return nil
            }
        }

        var isOperator: Bool {
            if case .op = self { return true }
            return false
        }
    }

    private func numpadRow(_ keys: [NumpadKey]) -> some View {
        HStack(spacing: AppSpacing.xs) {
            ForEach(keys, id: \.self) { key in
                Button {
                    HapticManager.numpadTap()
                    errorMessage = nil
                    switch key {
                    case .digit(let d): calc.tapDigit(d)
                    case .tripleZero: calc.tapTripleZero()
                    case .backspace: calc.tapBackspace()
                    case .op(let o): calc.tapOperator(o)
                    }
                } label: {
                    Group {
                        if let symbol = key.sfSymbol {
                            Image(systemName: symbol)
                                .font(.system(size: 19, weight: .semibold))
                        } else {
                            Text(key.label)
                                .font(.system(size: key == .tripleZero ? 18 : 22, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                        }
                    }
                    .foregroundStyle(key.isOperator ? AppColors.brandPrimary : AppColors.textPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .appleCardSurface(
                        cornerRadius: AppRadius.numpadKey,
                        tint: key.isOperator ? AppColors.brandPrimary : nil
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Logic Helpers

    private func configureInitialState() {
        if let tx = editingTransaction {
            txType = tx.type
            calc.setInitialAmount(tx.amount)
            selectedWallet = tx.wallet
            selectedToWallet = tx.toWallet
            selectedCategory = tx.category
            date = tx.date
            note = tx.note ?? ""
            selectedTags = Set((tx.tags ?? []).map(\.id))
            receiptData = tx.receiptImageData
            return
        }

        if let lastId = appState.lastUsedWalletId,
           let matched = activeWallets.first(where: { $0.id == lastId }) {
            selectedWallet = matched
        } else {
            selectedWallet = activeWallets.first
        }
        selectedToWallet = activeWallets.first(where: { $0.id != selectedWallet?.id }) ?? activeWallets.first

        if let presetCatId = appState.quickEntryPresetCategoryId,
           let matchedCat = allCategories.first(where: { $0.id == presetCatId }) {
            txType = matchedCat.type
            selectedCategory = matchedCat
            appState.quickEntryPresetCategoryId = nil
        } else {
            selectedCategory = smartCategories.first
        }
    }

    private func saveTransaction() {
        let finalAmount = calc.evaluate()
        guard finalAmount > 0 else {
            triggerError("Vui lòng nhập số tiền lớn hơn 0")
            return
        }
        guard let wallet = selectedWallet else {
            triggerError("Vui lòng chọn ví thanh toán")
            return
        }
        if txType == .transfer {
            guard let toWallet = selectedToWallet, toWallet.id != wallet.id else {
                triggerError("Ví nhận phải khác ví nguồn")
                return
            }
        } else if selectedCategory == nil {
            triggerError("Vui lòng chọn danh mục")
            return
        }

        let matchedTags = allTags.filter { selectedTags.contains($0.id) }
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)

        if let existing = editingTransaction {
            existing.type = txType
            existing.amount = finalAmount
            existing.date = date
            existing.note = trimmedNote.isEmpty ? nil : trimmedNote
            existing.wallet = wallet
            existing.toWallet = txType == .transfer ? selectedToWallet : nil
            existing.category = txType == .transfer ? nil : selectedCategory
            existing.tags = matchedTags
            existing.receiptImageData = receiptData
            existing.updatedAt = .now
        } else {
            let newTx = Transaction(
                type: txType,
                amount: finalAmount,
                date: date,
                note: trimmedNote.isEmpty ? nil : trimmedNote,
                wallet: wallet,
                toWallet: txType == .transfer ? selectedToWallet : nil,
                category: txType == .transfer ? nil : selectedCategory,
                tags: matchedTags,
                receiptImageData: receiptData
            )
            modelContext.insert(newTx)
            appState.lastUsedWalletId = wallet.id
            checkBudgetAlertIfNeeded(addedAmount: finalAmount)
        }

        try? modelContext.save()
        HapticManager.success()
        dismiss()
    }

    private func triggerError(_ message: String) {
        HapticManager.error()
        errorMessage = message
        withAnimation(.default) {
            shakeTrigger += 1
        }
    }

    private func checkBudgetAlertIfNeeded(addedAmount: Decimal) {
        guard txType == .expense else { return }
        let interval = FinanceCalculator.cycleDateInterval(for: date, cycleStartDay: appState.cycleStartDay)
        for budget in allBudgets {
            let applies = budget.isTotalBudget || budget.category?.id == selectedCategory?.id
            guard applies, budget.limitAmount > 0 else { continue }
            let previousSpent = FinanceCalculator.spentAmount(for: budget, transactions: allTransactions, in: interval)
            let newSpent = previousSpent + addedAmount
            let ratio = NSDecimalNumber(decimal: newSpent / budget.limitAmount).doubleValue
            if ratio >= 1.0 {
                HapticManager.warning()
                NotificationService.scheduleBudgetAlert(
                    title: "Vượt ngân sách \(budget.category?.name ?? "tháng")",
                    body: "Bạn đã chi \(CurrencyFormatter.format(newSpent)) / \(CurrencyFormatter.format(budget.limitAmount))."
                )
            } else if ratio >= Double(budget.alertThresholdPercent) / 100.0 {
                NotificationService.scheduleBudgetAlert(
                    title: "Sắp chạm hạn mức \(budget.category?.name ?? "tháng")",
                    body: "Đã tiêu \(Int(ratio * 100))% ngân sách kỳ này."
                )
            }
        }
    }

    private func handleSelectedPhoto(_ item: PhotosPickerItem) async {
        isScanningOCR = true
        defer { isScanningOCR = false }

        guard let rawData = try? await item.loadTransferable(type: Data.self) else { return }
        // Nén ảnh tối ưu dung lượng (max 1600px, JPEG 0.7) cho đồng bộ CloudKit CKAsset
        if let compressed = ImageCompressionService.compressReceipt(rawData, maxDimension: 1600, quality: 0.7) {
            receiptData = compressed
            let result = await ReceiptOCRService.scanReceipt(imageData: compressed)
            if let detected = result.detectedAmount, calc.currentDecimal == 0 {
                calc.setInitialAmount(detected)
                HapticManager.success()
            }
        }
    }

    private func shortDateLabel(_ d: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(d) { return "Hôm nay" }
        if cal.isDateInYesterday(d) { return "Hôm qua" }
        let df = DateFormatter()
        df.locale = Locale(identifier: "vi_VN")
        df.dateFormat = "dd/MM"
        return df.string(from: d)
    }
}

// MARK: - Sub-sheets for Quick Entry

private struct DateSelectionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var date: Date

    var body: some View {
        NavigationStack {
            VStack(spacing: AppSpacing.md) {
                HStack(spacing: AppSpacing.xs) {
                    quickDayButton("Hôm nay", offset: 0)
                    quickDayButton("Hôm qua", offset: -1)
                    quickDayButton("2 ngày trước", offset: -2)
                }
                .padding(.horizontal, AppSpacing.md)

                DatePicker("Chọn ngày", selection: $date, displayedComponents: [.date, .hourAndMinute])
                    .datePickerStyle(.graphical)
                    .padding(.horizontal, AppSpacing.md)
                Spacer()
            }
            .navigationTitle("Ngày giao dịch")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") { dismiss() }
                }
            }
        }
    }

    private func quickDayButton(_ title: String, offset: Int) -> some View {
        Button {
            HapticManager.selection()
            date = Calendar.current.date(byAdding: .day, value: offset, to: .now) ?? .now
            dismiss()
        } label: {
            Text(title)
                .font(AppTypography.caption)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(AppColors.brandPrimarySoft)
                .foregroundStyle(AppColors.brandPrimary)
                .clipShape(Capsule())
        }
    }
}

private struct TagPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Tag.name) private var tags: [Tag]

    @Binding var selectedTagIDs: Set<UUID>
    @State private var newTagName: String = ""

    var body: some View {
        NavigationStack {
            List {
                Section("Tạo thẻ mới") {
                    HStack {
                        TextField("vd: dulich, congtac", text: $newTagName)
                        Button("Thêm") {
                            let clean = newTagName.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "")
                            guard !clean.isEmpty else { return }
                            let tag = Tag(name: clean)
                            modelContext.insert(tag)
                            try? modelContext.save()
                            selectedTagIDs.insert(tag.id)
                            newTagName = ""
                            HapticManager.success()
                        }
                        .disabled(newTagName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }

                Section("Thẻ hiện có") {
                    if tags.isEmpty {
                        Text("Chưa có thẻ nào").foregroundStyle(AppColors.textSecondary)
                    } else {
                        ForEach(tags) { tag in
                            Button {
                                HapticManager.selection()
                                if selectedTagIDs.contains(tag.id) {
                                    selectedTagIDs.remove(tag.id)
                                } else {
                                    selectedTagIDs.insert(tag.id)
                                }
                            } label: {
                                HStack {
                                    Text("#\(tag.name)")
                                        .foregroundStyle(AppColors.textPrimary)
                                    Spacer()
                                    if selectedTagIDs.contains(tag.id) {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(AppColors.brandPrimary)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Gắn thẻ (Tags)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") { dismiss() }
                }
            }
        }
    }
}
