import SwiftData
import SwiftUI

struct AddBudgetSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    @State private var selectedCategory: Category? = nil
    @State private var limitText = ""
    @State private var period: BudgetPeriod = .monthly
    @State private var rollover = false
    @State private var alertPercent = 80

    var body: some View {
        NavigationStack {
            Form {
                Section("Phạm vi ngân sách") {
                    Picker("Danh mục", selection: $selectedCategory) {
                        Text("Tổng tất cả chi tiêu").tag(Category?.none)
                        ForEach(categories.filter { $0.type == .expense && !$0.isArchived }) { cat in
                            Text(cat.name).tag(Category?.some(cat))
                        }
                    }
                    TextField("Hạn mức (VND)", text: $limitText)
                        .keyboardType(.numberPad)
                    Picker("Chu kỳ", selection: $period) {
                        ForEach(BudgetPeriod.allCases) { p in
                            Text(p.displayName).tag(p)
                        }
                    }
                }

                Section("Tùy chọn thông minh") {
                    Stepper("Cảnh báo khi đạt \(alertPercent)%", value: $alertPercent, in: 50...95, step: 5)
                    Toggle("Cộng dồn số dư sang kỳ sau", isOn: $rollover)
                }
            }
            .navigationTitle("Tạo Ngân Sách")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        guard let limit = Decimal(string: limitText), limit > 0 else { return }
                        let budget = Budget(
                            category: selectedCategory,
                            limitAmount: limit,
                            period: period,
                            rolloverEnabled: rollover,
                            alertThresholdPercent: alertPercent
                        )
                        modelContext.insert(budget)
                        try? modelContext.save()
                        HapticManager.success()
                        dismiss()
                    }
                    .disabled((Decimal(string: limitText) ?? 0) <= 0)
                }
            }
        }
    }
}

struct AddRecurringSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Wallet.sortOrder) private var wallets: [Wallet]
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    @State private var title = ""
    @State private var type: TransactionType = .expense
    @State private var amountText = ""
    @State private var selectedWallet: Wallet?
    @State private var selectedCategory: Category?
    @State private var frequency: RecurringFrequency = .monthly
    @State private var nextRunDate: Date = .now
    @State private var autoCreate = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Thông tin giao dịch định kỳ") {
                    TextField("Tên khoản (vd: Tiền nhà, Netflix)", text: $title)
                    Picker("Loại", selection: $type) {
                        Text("Chi tiêu").tag(TransactionType.expense)
                        Text("Thu nhập").tag(TransactionType.income)
                    }
                    .pickerStyle(.segmented)
                    TextField("Số tiền (VND)", text: $amountText)
                        .keyboardType(.numberPad)
                }

                Section("Ví & Danh mục") {
                    Picker("Ví", selection: $selectedWallet) {
                        ForEach(wallets.filter { !$0.isArchived }) { w in
                            Text(w.name).tag(Wallet?.some(w))
                        }
                    }
                    Picker("Danh mục", selection: $selectedCategory) {
                        ForEach(categories.filter { $0.type == type && !$0.isArchived }) { c in
                            Text(c.name).tag(Category?.some(c))
                        }
                    }
                }

                Section("Lịch lặp") {
                    Picker("Tần suất", selection: $frequency) {
                        ForEach(RecurringFrequency.allCases) { f in
                            Text(f.displayName).tag(f)
                        }
                    }
                    DatePicker("Ngày thực hiện kế tiếp", selection: $nextRunDate, displayedComponents: .date)
                    Toggle("Tự động ghi sổ khi đến hạn", isOn: $autoCreate)
                }
            }
            .onAppear {
                selectedWallet = wallets.first
                selectedCategory = categories.first(where: { $0.type == type })
            }
            .navigationTitle("Tạo Lịch Định Kỳ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        guard let amount = Decimal(string: amountText), amount > 0 else { return }
                        let rule = RecurringRule(
                            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                            type: type,
                            amount: amount,
                            wallet: selectedWallet,
                            category: selectedCategory,
                            frequency: frequency,
                            nextRunDate: nextRunDate,
                            autoCreate: autoCreate
                        )
                        modelContext.insert(rule)
                        try? modelContext.save()
                        HapticManager.success()
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || (Decimal(string: amountText) ?? 0) <= 0)
                }
            }
        }
    }
}

struct AddGoalSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @State private var name = ""
    @State private var targetText = ""
    @State private var hasTargetDate = true
    @State private var targetDate = Calendar.current.date(byAdding: .month, value: 6, to: .now) ?? .now
    @State private var iconName = "airplane"
    @State private var colorHex = "#16A34A"

    private let icons = ["airplane", "iphone", "laptopcomputer", "car.fill", "house.fill", "shield.fill", "gift.fill"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Thông tin mục tiêu") {
                    TextField("Tên mục tiêu (vd: Du lịch Đà Lạt)", text: $name)
                    TextField("Số tiền mục tiêu (VND)", text: $targetText)
                        .keyboardType(.numberPad)
                    Toggle("Đặt ngày hoàn thành dự kiến", isOn: $hasTargetDate)
                    if hasTargetDate {
                        DatePicker("Ngày đích", selection: $targetDate, displayedComponents: .date)
                    }
                }

                Section("Biểu tượng") {
                    HStack(spacing: AppSpacing.sm) {
                        ForEach(icons, id: \.self) { icon in
                            Button {
                                HapticManager.selection()
                                iconName = icon
                            } label: {
                                let isSelected = iconName == icon
                                CategoryIconBadge(
                                    iconName: icon,
                                    colorHex: colorHex,
                                    diameter: 38,
                                    iconSize: 19,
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
                }
            }
            .navigationTitle("Tạo Mục Tiêu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        guard let target = Decimal(string: targetText), target > 0 else { return }
                        let goal = SavingsGoal(
                            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                            targetAmount: target,
                            targetDate: hasTargetDate ? targetDate : nil,
                            iconName: iconName,
                            colorHex: colorHex
                        )
                        modelContext.insert(goal)
                        try? modelContext.save()
                        HapticManager.success()
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || (Decimal(string: targetText) ?? 0) <= 0)
                }
            }
        }
    }
}
