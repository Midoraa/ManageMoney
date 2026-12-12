import SwiftUI

// MARK: - Ambient Liquid Glass Backdrop

/// Nền chuyển sắc môi trường siêu dịu để các bề mặt Liquid Glass có độ trong suốt và chiều sâu thực thụ
struct LiquidBackdropView: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            AppColors.bgCanvas

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(hex: "#3B82F6").opacity(colorScheme == .dark ? 0.24 : 0.14),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 10,
                            endRadius: w * 0.75
                        )
                    )
                    .frame(width: w * 1.2, height: w * 1.2)
                    .position(x: w * 0.15, y: h * 0.08)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(hex: "#06B6D4").opacity(colorScheme == .dark ? 0.18 : 0.11),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 10,
                            endRadius: w * 0.65
                        )
                    )
                    .frame(width: w, height: w)
                    .position(x: w * 0.9, y: h * 0.28)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(hex: "#8B5CF6").opacity(colorScheme == .dark ? 0.16 : 0.08),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 10,
                            endRadius: w * 0.7
                        )
                    )
                    .frame(width: w * 1.1, height: w * 1.1)
                    .position(x: w * 0.5, y: h * 0.82)
            }
            .blur(radius: 40)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Liquid Glass Surface Modifier

struct LiquidGlassModifier<S: InsettableShape>: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    let shape: S
    var material: Material = .ultraThinMaterial
    var tint: Color? = nil
    var showShadow: Bool = true

    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    shape.fill(material)
                    if let tint {
                        shape.fill(tint.opacity(colorScheme == .dark ? 0.14 : 0.08))
                    } else {
                        shape.fill(Color.white.opacity(colorScheme == .dark ? 0.04 : 0.35))
                    }
                }
            }
            .clipShape(shape)
            .overlay {
                shape
                    .strokeBorder(AppColors.glassRimGradient(colorScheme: colorScheme), lineWidth: 1)
            }
            .shadow(
                color: showShadow
                    ? Color.black.opacity(colorScheme == .dark ? 0.35 : 0.06)
                    : .clear,
                radius: colorScheme == .dark ? 18 : 14,
                x: 0,
                y: colorScheme == .dark ? 8 : 5
            )
    }
}

extension View {
    func liquidGlass(
        cornerRadius: CGFloat = AppRadius.card,
        material: Material = .ultraThinMaterial,
        tint: Color? = nil,
        showShadow: Bool = true
    ) -> some View {
        modifier(
            LiquidGlassModifier(
                shape: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous),
                material: material,
                tint: tint,
                showShadow: showShadow
            )
        )
    }

    func liquidGlassCapsule(
        material: Material = .ultraThinMaterial,
        tint: Color? = nil,
        showShadow: Bool = true
    ) -> some View {
        modifier(
            LiquidGlassModifier(
                shape: Capsule(),
                material: material,
                tint: tint,
                showShadow: showShadow
            )
        )
    }
}

// MARK: - App Card (Liquid Glass Card)

struct AppCard<Content: View>: View {
    var padding: CGFloat = AppSpacing.md
    var tint: Color? = nil
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .liquidGlass(cornerRadius: AppRadius.card, material: .ultraThinMaterial, tint: tint)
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

// MARK: - Category Icon Badge (Liquid Glass Orb)

struct CategoryIconBadge: View {
    @Environment(\.colorScheme) private var colorScheme
    let iconName: String
    let colorHex: String
    var diameter: CGFloat = 40
    var iconSize: CGFloat = 20

    var body: some View {
        ZStack {
            Circle()
                .fill(.ultraThinMaterial)
                .frame(width: diameter, height: diameter)
            Circle()
                .fill(AppColors.categoryBackground(hex: colorHex, colorScheme: colorScheme))
                .frame(width: diameter, height: diameter)
            Circle()
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(colorScheme == .dark ? 0.28 : 0.85),
                            Color(hex: colorHex).opacity(0.25)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.8
                )
                .frame(width: diameter, height: diameter)
            Image(systemName: iconName)
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(Color(hex: colorHex))
        }
    }
}

// MARK: - Button Styles (Liquid Glass Buttons)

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
        .background(
            LinearGradient(
                colors: [Color(hex: "#3B82F6"), Color(hex: "#1D4ED8")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.button, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.button, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.6), Color.white.opacity(0.1)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: AppColors.brandPrimary.opacity(0.32), radius: 12, x: 0, y: 6)
        .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
        .opacity(!isEnabled ? 0.4 : (configuration.isPressed ? 0.88 : 1.0))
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
            .liquidGlass(cornerRadius: AppRadius.button, material: .thinMaterial, tint: AppColors.brandPrimary, showShadow: false)
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(!isEnabled ? 0.4 : (configuration.isPressed ? 0.85 : 1.0))
            .animation(AppAnimation.quickSpring, value: configuration.isPressed)
    }
}

// MARK: - Budget Progress Bar with Pace Marker (Liquid Glass Track)

struct BudgetProgressBar: View {
    let progress: Double
    let paceRatio: Double
    var height: CGFloat = 10

    var body: some View {
        GeometryReader { geometry in
            let clampedProgress = min(max(progress, 0), 1.0)
            let clampedPace = min(max(paceRatio, 0), 1.0)
            let fillColor = AppColors.budgetColor(ratio: progress)

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.thinMaterial)
                    .overlay(Capsule().strokeBorder(AppColors.borderSubtle, lineWidth: 0.5))
                    .frame(height: height)

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [fillColor.opacity(0.85), fillColor],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(clampedProgress > 0 ? height : 0, geometry.size.width * clampedProgress), height: height)
                    .shadow(color: fillColor.opacity(0.35), radius: 4, x: 0, y: 1)
                    .animation(AppAnimation.sheetSpring, value: clampedProgress)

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

// MARK: - Undo Toast Banner (Liquid Glass Capsule)

struct UndoToastView: View {
    let message: String
    let onUndo: () -> Void

    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: "trash.circle.fill")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(AppColors.expense)

            Text(message)
                .font(AppTypography.subhead)
                .foregroundStyle(AppColors.textPrimary)
                .lineLimit(1)

            Spacer()

            Button("Hoàn tác") {
                HapticManager.selection()
                onUndo()
            }
            .font(AppTypography.bodyBold)
            .foregroundStyle(AppColors.brandPrimary)
            .frame(minWidth: 44, minHeight: 36)
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, AppSpacing.xs)
        .liquidGlassCapsule(material: .regularMaterial)
        .padding(.horizontal, AppSpacing.md)
    }
}

// MARK: - Bottom Sheet Presentation Modifiers (§4.2 & §6.6)

extension View {
    /// Bottom sheet chuẩn cho nội dung gọn/vừa: mở mặc định 1/2 màn hình (.medium), cho phép kéo lên .large
    func compactBottomSheet() -> some View {
        self
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(AppRadius.sheet)
            .presentationBackground(.ultraThinMaterial)
    }

    /// Bottom sheet cho màn hình nội dung dày (Quick Entry, Cài đặt, Danh sách dài)
    func fullBottomSheet() -> some View {
        self
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(AppRadius.sheet)
            .presentationBackground(.ultraThinMaterial)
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
