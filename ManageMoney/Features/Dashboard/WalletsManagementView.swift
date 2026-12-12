import SwiftData
import SwiftUI

struct WalletsManagementView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    @Query(sort: \Wallet.sortOrder) private var wallets: [Wallet]
    @Query private var transactions: [Transaction]

    @State private var showAddWallet = false
    @State private var walletToAdjust: Wallet? = nil
    @State private var adjustBalanceText: String = ""

    var body: some View {
        NavigationStack {
            List {
                ForEach(wallets.filter { !$0.isArchived }) { wallet in
                    let currentBal = FinanceCalculator.balance(for: wallet, transactions: transactions)
                    HStack(spacing: AppSpacing.sm) {
                        CategoryIconBadge(
                            iconName: wallet.iconName,
                            colorHex: wallet.colorHex,
                            diameter: 40,
                            iconSize: 18
                        )
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(wallet.name)
                                    .font(AppTypography.bodyMedium)
                                    .foregroundStyle(AppColors.textPrimary)
                                if !wallet.includeInTotal {
                                    Text("Ẩn khỏi tổng")
                                        .font(AppTypography.micro)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(AppColors.borderSubtle)
                                        .clipShape(Capsule())
                                }
                            }
                            Text(wallet.type.displayName)
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textSecondary)
                            if wallet.type == .credit, let limit = wallet.creditLimit {
                                Text("Hạn mức: \(CurrencyFormatter.format(limit, compact: true)) · Sao kê ngày \(wallet.statementDay ?? 1)")
                                    .font(AppTypography.micro)
                                    .foregroundStyle(AppColors.textTertiary)
                            }
                        }
                        Spacer()
                        MoneyText(
                            amount: currentBal,
                            currencyCode: wallet.currencyCode,
                            isPrivate: appState.isPrivacyMode,
                            font: AppTypography.bodyBold,
                            color: AppColors.textPrimary
                        )
                    }
                    .swipeActions(edge: .trailing) {
                        Button("Điều chỉnh") {
                            walletToAdjust = wallet
                            adjustBalanceText = NSDecimalNumber(decimal: currentBal).stringValue
                        }
                        .tint(AppColors.brandPrimary)
                    }
                }
            }
            .navigationTitle("Quản lý Ví")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddWallet = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(AppColors.textPrimary)
                    }
                }
            }
            .sheet(isPresented: $showAddWallet) {
                AddWalletSheet()
                    .compactBottomSheet()
            }
            .alert("Điều chỉnh số dư thực tế", isPresented: Binding(
                get: { walletToAdjust != nil },
                set: { if !$0 { walletToAdjust = nil } }
            )) {
                TextField("Số dư thực tế", text: $adjustBalanceText)
                    .keyboardType(.numberPad)
                Button("Hủy", role: .cancel) { walletToAdjust = nil }
                Button("Cập nhật") {
                    if let w = walletToAdjust, let target = Decimal(string: adjustBalanceText) {
                        adjustBalance(for: w, targetBalance: target)
                    }
                    walletToAdjust = nil
                }
            } message: {
                Text("App sẽ tự động tạo bút toán điều chỉnh chênh lệch cho ví này.")
            }
        }
    }

    private func adjustBalance(for wallet: Wallet, targetBalance: Decimal) {
        let current = FinanceCalculator.balance(for: wallet, transactions: transactions)
        let diff = targetBalance - current
        guard diff != 0 else { return }

        let tx = Transaction(
            type: diff > 0 ? .income : .expense,
            amount: abs(diff),
            date: .now,
            note: "Điều chỉnh số dư ví",
            wallet: wallet
        )
        modelContext.insert(tx)
        try? modelContext.save()
        HapticManager.success()
    }
}

private struct AddWalletSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var name = ""
    @State private var type: WalletType = .bank
    @State private var currencyCode = "VND"
    @State private var initialBalanceText = "0"
    @State private var creditLimitText = ""
    @State private var statementDay = 25
    @State private var dueDay = 10
    @State private var includeInTotal = true
    @State private var colorHex = "#2563EB"

    private let colorPalette = ["#2563EB", "#16A34A", "#EA580C", "#D946EF", "#7C3AED", "#0284C7", "#DC2626"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Thông tin ví") {
                    TextField("Tên ví (vd: Techcombank, Tiền mặt)", text: $name)
                    Picker("Loại ví", selection: $type) {
                        ForEach(WalletType.allCases) { item in
                            Text(item.displayName).tag(item)
                        }
                    }
                    Picker("Tiền tệ", selection: $currencyCode) {
                        Text("VND (₫)").tag("VND")
                        Text("USD ($)").tag("USD")
                        Text("EUR (€)").tag("EUR")
                        Text("JPY (¥)").tag("JPY")
                    }
                    TextField("Số dư ban đầu", text: $initialBalanceText)
                        .keyboardType(.numberPad)
                    Toggle("Tính vào tổng số dư khả dụng", isOn: $includeInTotal)
                }

                if type == .credit {
                    Section("Cài đặt Thẻ tín dụng") {
                        TextField("Hạn mức tín dụng", text: $creditLimitText)
                            .keyboardType(.numberPad)
                        Stepper("Ngày sao kê: mùng \(statementDay)", value: $statementDay, in: 1...28)
                        Stepper("Ngày đến hạn: mùng \(dueDay)", value: $dueDay, in: 1...28)
                    }
                }

                Section("Màu nhận diện") {
                    HStack(spacing: AppSpacing.sm) {
                        ForEach(colorPalette, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 30, height: 30)
                                .overlay(
                                    Circle().strokeBorder(.white, lineWidth: colorHex == hex ? 3 : 0)
                                )
                                .onTapGesture {
                                    HapticManager.selection()
                                    colorHex = hex
                                }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Thêm Ví Mới")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        let initial = Decimal(string: initialBalanceText) ?? 0
                        let limit = type == .credit ? Decimal(string: creditLimitText) : nil
                        let wallet = Wallet(
                            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                            type: type,
                            currencyCode: currencyCode,
                            initialBalance: initial,
                            creditLimit: limit,
                            statementDay: type == .credit ? statementDay : nil,
                            dueDay: type == .credit ? dueDay : nil,
                            includeInTotal: includeInTotal,
                            colorHex: colorHex
                        )
                        modelContext.insert(wallet)
                        try? modelContext.save()
                        HapticManager.success()
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
