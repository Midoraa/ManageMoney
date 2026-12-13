import SwiftUI

/// Dòng giao dịch chuẩn 3 cột tuân thủ bo-rule-giao-dien-ios.md §6.1
struct TransactionRowView: View {
    let transaction: Transaction
    let isPrivacyMode: Bool
    var showTimeInsteadOfDate: Bool = true

    private var iconName: String {
        if transaction.type == .transfer {
            return "arrow.left.arrow.right"
        }
        return transaction.category?.iconName ?? "circle.fill"
    }

    private var colorHex: String {
        if transaction.type == .transfer {
            return "#0284C7"
        }
        return transaction.category?.colorHex ?? "#6B7280"
    }

    private var primaryTitle: String {
        if transaction.type == .transfer {
            if let note = transaction.note, !note.isEmpty { return note }
            let from = transaction.wallet?.name ?? "Ví nguồn"
            let to = transaction.toWallet?.name ?? "Ví nhận"
            return "\(from) → \(to)"
        }
        if let note = transaction.note, !note.isEmpty {
            return note
        }
        return transaction.category?.name ?? "Giao dịch"
    }

    private var secondarySubtitle: String {
        let walletName = transaction.wallet?.name ?? "Ví"
        if transaction.type == .transfer {
            return "Chuyển khoản · \(formattedTime)"
        }
        if let note = transaction.note, !note.isEmpty {
            let catName = transaction.category?.name ?? "Khác"
            return "\(catName) · \(walletName)"
        }
        return "\(walletName) · \(formattedTime)"
    }

    private var formattedTime: String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "vi_VN")
        df.dateFormat = showTimeInsteadOfDate ? "HH:mm" : "dd/MM"
        return df.string(from: transaction.date)
    }

    private var amountColor: Color {
        switch transaction.type {
        case .income: return AppColors.income
        case .expense: return AppColors.textPrimary
        case .transfer: return AppColors.transfer
        }
    }

    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            CategoryIconBadge(
                iconName: iconName,
                colorHex: colorHex,
                diameter: 40,
                iconSize: 20
            )

            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Text(primaryTitle)
                    .font(AppTypography.bodyMedium)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)

                HStack(spacing: 4) {
                    Text(secondarySubtitle)
                        .font(AppTypography.subhead)
                        .foregroundStyle(AppColors.textSecondary)
                        .lineLimit(1)

                    if transaction.receiptImageData != nil {
                        Image(systemName: "paperclip")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
            }

            Spacer(minLength: AppSpacing.xs)

            if transaction.type == .transfer {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(AppColors.transfer)
                    MoneyText(
                        amount: transaction.amount,
                        currencyCode: transaction.wallet?.currencyCode ?? "VND",
                        isPrivate: isPrivacyMode,
                        font: AppTypography.bodyBold,
                        color: amountColor
                    )
                }
            } else {
                MoneyText(
                    amount: transaction.amount,
                    currencyCode: transaction.wallet?.currencyCode ?? "VND",
                    signed: transaction.type == .income,
                    forceNegative: transaction.type == .expense,
                    isPrivate: isPrivacyMode,
                    font: AppTypography.bodyBold,
                    color: amountColor
                )
            }
        }
        .frame(minHeight: 62)
        .contentShape(Rectangle())
    }
}
