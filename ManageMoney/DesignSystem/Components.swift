import SwiftUI

// MARK: - App Card (§4.3 & §6.2)

struct AppCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    var padding: CGFloat = AppSpacing.md
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background(AppColors.bgSurface)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                    .strokeBorder(
                        colorScheme == .dark ? AppColors.borderElevatedDark : .clear,
                        lineWidth: 0.5
                    )
            )
            .shadow(
                color: colorScheme == .dark ? .clear : Color.black.opacity(0.04),
                radius: 8,
                x: 0,
                y: 2
            )
    }
}

// MARK: - Money Text (§3.2: monospacedDigit + no truncation)

struct MoneyText: View {
    let amount: Decimal
    var currencyCode: String = "VND"
    var signed: Bool = false
    var forceNegative: Bool = false
    var compact: Bool = false
    var isPrivate: Bool = false
    var font: Font = AppTypography.bodyBold
    var color: Color = AppColors.textPrimary

    var body: some View {
        Text(
            CurrencyFormatter.format(
                amount,
                currencyCode: currencyCode,
                signed: signed,
                forceNegative: forceNegative,
                compact: compact,
                isPrivate: isPrivate
            )
        )
        .font(font)
        .monospacedDigit()
        .foregroundStyle(color)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .contentTransition(.numericText())
    }
}

// MARK: - Category Icon Badge (§2.2 & §7)

struct CategoryIconBadge: View {
    @Environment(\.colorScheme) private var colorScheme
    let iconName: String
    let colorHex: String
    var diameter: CGFloat = 40
    var iconSize: CGFloat = 20

    var body: some View {
        ZStack {
            Circle()
                .fill(AppColors.categoryBackground(hex: colorHex, colorScheme: colorScheme))
                .frame(width: diameter, height: diameter)
            Image(systemName: iconName)
                .font(.system(size: iconSize, weight: .medium))
                .foregroundStyle(Color(hex: colorHex))
        }
    }
}

// MARK: - Button Styles (§6.3)

struct PrimaryButtonStyle: ButtonStyle {
    var isLoading: Bool = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        ZStack {
            configuration.label
                .opacity(isLoading ? 0 : 1)
            if isLoading {
                ProgressView()
                    .tint(.white)
            }
        }
        .font(AppTypography.bodyBold)
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .frame(height: 52)
        .background(AppColors.brandPrimary)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.button, style: .continuous))
        .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
        .opacity(!isEnabled ? 0.4 : (configuration.isPressed ? 0.85 : 1.0))
        .animation(AppAnimation.quickSpring, value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppTypography.bodyBold)
            .foregroundStyle(AppColors.brandPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(AppColors.brandPrimarySoft)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.miniCard, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(!isEnabled ? 0.4 : (configuration.isPressed ? 0.85 : 1.0))
            .animation(AppAnimation.quickSpring, value: configuration.isPressed)
    }
}

// MARK: - Budget Progress Bar with Pace Marker (§6.4)

struct BudgetProgressBar: View {
    let progress: Double // 0.0 ... 1.5+
    let paceRatio: Double // 0.0 ... 1.0 (tỷ lệ ngày đã trôi qua trong chu kỳ)
    var height: CGFloat = 10

    var body: some View {
        GeometryReader { geometry in
            let clampedProgress = min(max(progress, 0), 1.0)
            let clampedPace = min(max(paceRatio, 0), 1.0)

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(AppColors.borderSubtle.opacity(0.7))
                    .frame(height: height)

                Capsule()
                    .fill(AppColors.budgetColor(ratio: progress))
                    .frame(width: geometry.size.width * clampedProgress, height: height)
                    .animation(AppAnimation.sheetSpring, value: clampedProgress)

                // Pace Marker (§6.4)
                if paceRatio > 0 && paceRatio < 1 {
                    RoundedRectangle(cornerRadius: 1)
                        .fill(AppColors.textPrimary.opacity(0.75))
                        .frame(width: 2, height: height + 4)
                        .offset(x: max(0, geometry.size.width * clampedPace - 1))
                }
            }
        }
        .frame(height: height + 4)
    }
}

// MARK: - Empty State (§9.1)

struct EmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String
    var buttonTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: AppSpacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 48, weight: .regular))
                .foregroundStyle(AppColors.textTertiary)
                .padding(.bottom, AppSpacing.xxs)

            Text(title)
                .font(AppTypography.sectionTitle)
                .foregroundStyle(AppColors.textPrimary)
                .lineLimit(1)

            Text(subtitle)
                .font(AppTypography.subhead)
                .foregroundStyle(AppColors.textSecondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)

            if let buttonTitle, let action {
                Button(buttonTitle, action: action)
                    .buttonStyle(SecondaryButtonStyle())
                    .frame(maxWidth: 240)
                    .padding(.top, AppSpacing.xs)
            }
        }
        .padding(AppSpacing.xxl)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Undo Toast Banner (§6.6)

struct UndoToastView: View {
    let message: String
    let onUndo: () -> Void

    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: "trash.circle.fill")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(.white.opacity(0.9))

            Text(message)
                .font(AppTypography.subhead)
                .foregroundStyle(.white)
                .lineLimit(1)

            Spacer()

            Button("Hoàn tác") {
                HapticManager.selection()
                onUndo()
            }
            .font(AppTypography.bodyBold)
            .foregroundStyle(AppColors.warning)
            .frame(minWidth: 44, minHeight: 36)
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, AppSpacing.sm)
        .background(Color(hex: "#1F2937"))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.button, style: .continuous))
        .shadow(color: Color.black.opacity(0.2), radius: 12, x: 0, y: 4)
        .padding(.horizontal, AppSpacing.md)
    }
}

// MARK: - Shake Effect for Validation Errors (§9.3)

struct ShakeEffect: GeometryEffect {
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(
            CGAffineTransform(translationX: 6 * sin(animatableData * .pi * 3), y: 0)
        )
    }
}
