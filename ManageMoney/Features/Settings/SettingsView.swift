import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]

    @State private var showWallets = false
    @State private var showCategories = false
    @State private var showRecentlyDeleted = false
    @State private var csvURL: URL? = nil

    private var deletedTransactionsCount: Int {
        transactions.filter(\.isSoftDeleted).count
    }

    private var syncStatusColor: Color {
        switch appState.syncMonitor.status {
        case .available, .syncing: return AppColors.income
        case .offline: return AppColors.warning
        case .noAccount, .restricted, .temporarilyUnavailable: return AppColors.expense
        case .localOnly: return AppColors.textSecondary
        }
    }

    var body: some View {
        @Bindable var bindableState = appState

        NavigationStack {
            Form {
                Section(appState.t("Quản lý dữ liệu", en: "Data Management")) {
                    Button {
                        showWallets = true
                    } label: {
                        Label(appState.t("Quản lý Ví & Tài khoản", en: "Wallets & Accounts"), systemImage: "wallet.pass")
                    }

                    Button {
                        showCategories = true
                    } label: {
                        Label(appState.t("Quản lý Danh mục", en: "Categories"), systemImage: "square.grid.2x2")
                    }

                    Stepper(
                        appState.t(
                            "Ngày bắt đầu chu kỳ: mùng \(appState.cycleStartDay)",
                            en: "Cycle start day: day \(appState.cycleStartDay)"
                        ),
                        value: $bindableState.cycleStartDay,
                        in: 1...28
                    )
                }

                Section(appState.t("Trải nghiệm nhập liệu siêu tốc", en: "Quick Entry Experience")) {
                    Toggle(appState.t("Phản hồi rung (Haptics)", en: "Haptic Feedback"), isOn: $bindableState.hapticsEnabled)
                    Toggle(appState.t("Tự lưu ngay khi chạm danh mục", en: "Auto-save on category tap"), isOn: $bindableState.autoSaveOnCategoryTap)
                }

                Section(appState.t("Bảo mật & Giao diện", en: "Security & Appearance")) {
                    Toggle(appState.t("Khóa ứng dụng bằng Face ID", en: "Face ID App Lock"), isOn: $bindableState.isBiometricLockEnabled)
                    Toggle(appState.t("Chế độ riêng tư (Ẩn số dư)", en: "Privacy Mode (Hide balances)"), isOn: $bindableState.isPrivacyMode)

                    Picker(selection: $bindableState.appearance) {
                        ForEach(AppAppearance.allCases) { mode in
                            Text(mode.displayName(for: appState.language)).tag(mode)
                        }
                    } label: {
                        Label(appState.t("Giao diện", en: "Appearance"), systemImage: "paintbrush")
                    }

                    Picker(selection: $bindableState.language) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text(lang.displayName).tag(lang)
                        }
                    } label: {
                        Label(appState.t("Ngôn ngữ", en: "Language"), systemImage: "globe")
                    }
                    .onChange(of: appState.language) { _, _ in
                        HapticManager.selection()
                    }
                }

                Section {
                    Button {
                        Task {
                            await appState.syncMonitor.refreshAccountStatus()
                        }
                    } label: {
                        HStack(spacing: AppSpacing.sm) {
                            Label(
                                appState.t("Đồng bộ iCloud (iPhone & iPad)", en: "iCloud Sync (iPhone & iPad)"),
                                systemImage: appState.syncMonitor.status.symbolName
                            )
                            .foregroundStyle(AppColors.textPrimary)

                            Spacer()

                            VStack(alignment: .trailing, spacing: 2) {
                                Text(appState.syncMonitor.status.localizedTitle(for: appState.language))
                                    .font(AppTypography.caption)
                                    .foregroundStyle(syncStatusColor)
                                if let lastSynced = appState.syncMonitor.lastSyncedAt {
                                    Text(lastSynced, style: .relative)
                                        .font(AppTypography.micro)
                                        .foregroundStyle(AppColors.textTertiary)
                                }
                            }
                        }
                    }

                    Button {
                        showRecentlyDeleted = true
                    } label: {
                        HStack {
                            Label(
                                appState.t("Đã xóa gần đây (30 ngày)", en: "Recently Deleted (30 Days)"),
                                systemImage: "trash"
                            )
                            .foregroundStyle(AppColors.textPrimary)
                            Spacer()
                            if deletedTransactionsCount > 0 {
                                Text("\(deletedTransactionsCount)")
                                    .font(AppTypography.caption)
                                    .monospacedDigit()
                                    .foregroundStyle(AppColors.textSecondary)
                            }
                        }
                    }

                    if let csvURL {
                        ShareLink(item: csvURL) {
                            Label(appState.t("Xuất toàn bộ giao dịch (.CSV)", en: "Export all transactions (.CSV)"), systemImage: "tablecells")
                        }
                    }
                } header: {
                    Text(appState.t("Đồng bộ iCloud & Sao lưu", en: "iCloud Sync & Backup"))
                } footer: {
                    Text(appState.syncMonitor.status.localizedDetail(for: appState.language))
                }

                Section(appState.t("Tích hợp nhanh iOS", en: "iOS Shortcuts")) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Action Button & Apple Pay Shortcuts")
                            .font(AppTypography.bodyMedium)
                        Text(appState.t(
                            "Mở app Phím tắt (Shortcuts) → tìm \"Ghi chi tiêu nhanh\" để gắn vào nút Action Button hoặc tự động hóa khi chạm Apple Pay.",
                            en: "Open the Shortcuts app → search \"Ghi chi tiêu nhanh\" to assign to the Action Button or automate Apple Pay."
                        ))
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    .padding(.vertical, 2)
                }
            }
            .navigationTitle(appState.t("Cài đặt", en: "Settings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(appState.t("Xong", en: "Done")) { dismiss() }
                }
            }
            .onAppear {
                csvURL = ExportService.exportCSV(transactions: transactions)
                Task {
                    await appState.syncMonitor.refreshAccountStatus()
                }
            }
            .sheet(isPresented: $showWallets) {
                WalletsManagementView()
                    .compactBottomSheet()
            }
            .sheet(isPresented: $showCategories) {
                CategoryManagementView()
                    .fullBottomSheet()
            }
            .sheet(isPresented: $showRecentlyDeleted) {
                RecentlyDeletedTransactionsView()
                    .compactBottomSheet()
            }
        }
    }
}

struct CategoryManagementView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    @State private var selectedType: TransactionType = .expense
    @State private var showAddCategory = false
    @State private var newName = ""
    @State private var newIcon = "tag.fill"
    @State private var newColor = "#2563EB"

    private let iconOptions = ["fork.knife", "cup.and.saucer.fill", "car.fill", "house.fill", "bag.fill", "bolt.fill", "heart.fill", "book.fill", "airplane", "gift.fill", "gamecontroller.fill", "briefcase.fill"]
    private let colorOptions = ["#EA580C", "#2563EB", "#16A34A", "#EC4899", "#7C3AED", "#D97706", "#DC2626", "#0D9488"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Loại danh mục", selection: $selectedType) {
                    Text("Chi tiêu").tag(TransactionType.expense)
                    Text("Thu nhập").tag(TransactionType.income)
                }
                .pickerStyle(.segmented)
                .padding(AppSpacing.md)

                List {
                    ForEach(categories.filter { $0.type == selectedType && !$0.isArchived }) { cat in
                        HStack(spacing: AppSpacing.sm) {
                            CategoryIconBadge(iconName: cat.iconName, colorHex: cat.colorHex, diameter: 36, iconSize: 16)
                            Text(cat.name)
                                .font(AppTypography.body)
                            Spacer()
                        }
                        .swipeActions {
                            Button("Ẩn", role: .destructive) {
                                cat.isArchived = true
                                try? modelContext.save()
                            }
                        }
                    }
                }
            }
            .navigationTitle("Quản lý Danh mục")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Đóng") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddCategory = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(AppColors.textPrimary)
                    }
                }
            }
            .sheet(isPresented: $showAddCategory) {
                NavigationStack {
                    Form {
                        TextField("Tên danh mục mới", text: $newName)
                        Section("Biểu tượng") {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                                ForEach(iconOptions, id: \.self) { icon in
                                    Button {
                                        newIcon = icon
                                    } label: {
                                        let isSelected = newIcon == icon
                                        CategoryIconBadge(
                                            iconName: icon,
                                            colorHex: newColor,
                                            diameter: 38,
                                            iconSize: 18,
                                            tintColor: colorScheme == .dark
                                                ? (isSelected ? AppColors.brandPrimary : AppColors.textSecondary)
                                                : (isSelected ? nil : AppColors.textSecondary)
                                        )
                                        .overlay {
                                            if colorScheme == .light && isSelected {
                                                Circle()
                                                    .strokeBorder(AppColors.brandPrimary, lineWidth: 2)
                                            }
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        Section("Màu sắc") {
                            HStack(spacing: 12) {
                                ForEach(colorOptions, id: \.self) { hex in
                                    Circle()
                                        .fill(Color(hex: hex))
                                        .frame(width: 28, height: 28)
                                        .overlay(Circle().strokeBorder(.white, lineWidth: newColor == hex ? 3 : 0))
                                        .onTapGesture { newColor = hex }
                                }
                            }
                        }
                    }
                    .navigationTitle("Thêm Danh Mục")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button("Hủy") { showAddCategory = false } }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Lưu") {
                                let clean = newName.trimmingCharacters(in: .whitespacesAndNewlines)
                                guard !clean.isEmpty else { return }
                                let cat = Category(
                                    name: clean,
                                    type: selectedType,
                                    iconName: newIcon,
                                    colorHex: newColor,
                                    sortOrder: categories.count
                                )
                                modelContext.insert(cat)
                                try? modelContext.save()
                                newName = ""
                                showAddCategory = false
                                HapticManager.success()
                            }
                            .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                }
                .compactBottomSheet()
            }
        }
    }
}

// MARK: - Recently Deleted Transactions (30-Day Soft Delete Recovery)

struct RecentlyDeletedTransactionsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    @Query(sort: \Transaction.updatedAt, order: .reverse) private var allTransactions: [Transaction]

    private var deletedTransactions: [Transaction] {
        allTransactions.filter(\.isSoftDeleted)
    }

    var body: some View {
        NavigationStack {
            Group {
                if deletedTransactions.isEmpty {
                    EmptyStateView(
                        icon: "trash",
                        title: appState.t("Thùng rác trống", en: "No Recently Deleted"),
                        subtitle: appState.t(
                            "Các giao dịch đã xóa sẽ được lưu tạm tại đây 30 ngày để bạn khôi phục khi cần.",
                            en: "Deleted transactions are kept here for 30 days so you can recover them anytime."
                        )
                    )
                } else {
                    List {
                        ForEach(deletedTransactions) { tx in
                            TransactionRowView(
                                transaction: tx,
                                isPrivacyMode: appState.isPrivacyMode,
                                showTimeInsteadOfDate: false
                            )
                            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                Button {
                                    restore(tx)
                                } label: {
                                    Label(appState.t("Khôi phục", en: "Restore"), systemImage: "arrow.uturn.backward")
                                }
                                .tint(AppColors.income)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    permanentlyDelete(tx)
                                } label: {
                                    Label(appState.t("Xóa vĩnh viễn", en: "Delete Permanently"), systemImage: "trash")
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle(appState.t("Đã xóa gần đây", en: "Recently Deleted"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(appState.t("Đóng", en: "Close")) { dismiss() }
                }
                if !deletedTransactions.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(appState.t("Dọn sạch", en: "Empty"), role: .destructive) {
                            emptyTrash()
                        }
                    }
                }
            }
        }
    }

    private func restore(_ tx: Transaction) {
        tx.deletedAt = nil
        tx.updatedAt = .now
        try? modelContext.save()
        HapticManager.success()
    }

    private func permanentlyDelete(_ tx: Transaction) {
        modelContext.delete(tx)
        try? modelContext.save()
        HapticManager.mediumImpact()
    }

    private func emptyTrash() {
        for tx in deletedTransactions {
            modelContext.delete(tx)
        }
        try? modelContext.save()
        HapticManager.mediumImpact()
    }
}
