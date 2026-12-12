import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]

    @State private var showWallets = false
    @State private var showCategories = false
    @State private var csvURL: URL? = nil

    var body: some View {
        @Bindable var bindableState = appState

        NavigationStack {
            Form {
                Section("Quản lý dữ liệu") {
                    Button {
                        showWallets = true
                    } label: {
                        Label("Quản lý Ví & Tài khoản", systemImage: "wallet.pass.fill")
                    }

                    Button {
                        showCategories = true
                    } label: {
                        Label("Quản lý Danh mục", systemImage: "square.grid.2x2.fill")
                    }

                    Stepper("Ngày bắt đầu chu kỳ: mùng \(appState.cycleStartDay)", value: $bindableState.cycleStartDay, in: 1...28)
                }

                Section("Trải nghiệm nhập liệu siêu tốc") {
                    Toggle("Phản hồi rung (Haptics)", isOn: $bindableState.hapticsEnabled)
                    Toggle("Tự lưu ngay khi chạm danh mục", isOn: $bindableState.autoSaveOnCategoryTap)
                }

                Section("Bảo mật & Giao diện") {
                    Toggle("Khóa ứng dụng bằng Face ID", isOn: $bindableState.isBiometricLockEnabled)
                    Toggle("Chế độ riêng tư (Ẩn số dư)", isOn: $bindableState.isPrivacyMode)
                    Picker("Giao diện", selection: $bindableState.appearance) {
                        ForEach(AppAppearance.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                }

                Section("Sao lưu & Xuất dữ liệu") {
                    if let csvURL {
                        ShareLink(item: csvURL) {
                            Label("Xuất toàn bộ giao dịch (.CSV)", systemImage: "tablecells")
                        }
                    }
                    HStack {
                        Label("Đồng bộ iCloud", systemImage: "icloud.fill")
                        Spacer()
                        Text("Sẵn sàng (Offline-first)")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }

                Section("Tích hợp nhanh iOS") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Action Button & Apple Pay Shortcuts")
                            .font(AppTypography.bodyMedium)
                        Text("Mở app Phím tắt (Shortcuts) → tìm \"Ghi chi tiêu nhanh\" để gắn vào nút Action Button hoặc tự động hóa khi chạm Apple Pay.")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    .padding(.vertical, 2)
                }
            }
            .navigationTitle("Cài đặt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") { dismiss() }
                }
            }
            .onAppear {
                csvURL = ExportService.exportCSV(transactions: transactions)
            }
            .sheet(isPresented: $showWallets) {
                WalletsManagementView()
                    .compactBottomSheet()
            }
            .sheet(isPresented: $showCategories) {
                CategoryManagementView()
                    .fullBottomSheet()
            }
        }
    }
}

struct CategoryManagementView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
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
                    Button { showAddCategory = true } label: { Image(systemName: "plus") }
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
                                        CategoryIconBadge(
                                            iconName: icon,
                                            colorHex: newIcon == icon ? newColor : "#6B7280",
                                            diameter: 38,
                                            iconSize: 16
                                        )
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
