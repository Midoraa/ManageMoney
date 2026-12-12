import SwiftUI
import UIKit

// MARK: - Color Tokens (Tuân thủ bo-rule-giao-dien-ios.md §2)

enum AppColors {
    static let brandPrimary = Color.adaptive(light: "#2563EB", dark: "#3B82F6")
    static let brandPrimarySoft = Color.adaptive(light: "#EFF6FF", dark: "#1E3A8A", darkAlpha: 0.30)

    static let bgCanvas = Color.adaptive(light: "#F2F2F7", dark: "#000000")
    static let bgSurface = Color.adaptive(light: "#FFFFFF", dark: "#1C1C1E")
    static let bgSurfaceElevated = Color.adaptive(light: "#FFFFFF", dark: "#2C2C2E")

    static let textPrimary = Color.adaptive(light: "#111827", dark: "#F9FAFB")
    static let textSecondary = Color.adaptive(light: "#6B7280", dark: "#9CA3AF")
    static let textTertiary = Color.adaptive(light: "#9CA3AF", dark: "#636366")

    static let borderSubtle = Color.adaptive(light: "#E5E7EB", dark: "#FFFFFF", darkAlpha: 0.10)
    static let borderElevatedDark = Color.adaptive(light: "#E5E7EB", lightAlpha: 0.5, dark: "#FFFFFF", darkAlpha: 0.08)

    static let income = Color.adaptive(light: "#16A34A", dark: "#22C55E")
    static let expense = Color.adaptive(light: "#DC2626", dark: "#EF4444")
    static let warning = Color.adaptive(light: "#D97706", dark: "#F59E0B")
    static let transfer = Color.adaptive(light: "#0284C7", dark: "#38BDF8")

    /// Nền icon danh mục: 12% Light Mode / 20% Dark Mode
    static func categoryBackground(hex: String, colorScheme: ColorScheme) -> Color {
        Color(hex: hex).opacity(colorScheme == .dark ? 0.20 : 0.12)
    }

    /// Màu thanh ngân sách tự động theo ngưỡng: <80% Xanh, 80–99% Cam, >=100% Đỏ
    static func budgetColor(ratio: Double) -> Color {
        if ratio >= 1.0 {
            return expense
        } else if ratio >= 0.8 {
            return warning
        } else {
            return income
        }
    }
}

// MARK: - Color Hex & Adaptive Helpers

extension Color {
    init(hex: String, alpha: Double = 1.0) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (37, 99, 235)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: alpha
        )
    }

    static func adaptive(
        light: String,
        lightAlpha: Double = 1.0,
        dark: String,
        darkAlpha: Double = 1.0
    ) -> Color {
        Color(UIColor { traitCollection in
            if traitCollection.userInterfaceStyle == .dark {
                return UIColor(Color(hex: dark, alpha: darkAlpha))
            } else {
                return UIColor(Color(hex: light, alpha: lightAlpha))
            }
        })
    }
}

// MARK: - Typography Tokens (Tuân thủ §3.1)

enum AppTypography {
    static let heroAmount = Font.system(size: 34, weight: .bold, design: .rounded)
    static let screenTitle = Font.system(size: 28, weight: .bold, design: .default)
    static let cardAmount = Font.system(size: 22, weight: .semibold, design: .rounded)
    static let sectionTitle = Font.system(size: 17, weight: .semibold, design: .default)
    static let body = Font.system(size: 16, weight: .regular, design: .default)
    static let bodyMedium = Font.system(size: 16, weight: .medium, design: .default)
    static let bodyBold = Font.system(size: 16, weight: .semibold, design: .default)
    static let subhead = Font.system(size: 14, weight: .regular, design: .default)
    static let caption = Font.system(size: 12, weight: .medium, design: .default)
    static let micro = Font.system(size: 10, weight: .medium, design: .default)
}

// MARK: - Spacing Tokens (4pt / 8pt Grid — §4.1)

enum AppSpacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 20
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
}

// MARK: - Corner Radius Tokens (Concentric — §4.2)

enum AppRadius {
    static let sheet: CGFloat = 26
    static let card: CGFloat = 18
    static let button: CGFloat = 14
    static let numpadKey: CGFloat = 12
    static let miniCard: CGFloat = 12
    static let badge: CGFloat = 10
    static let pill: CGFloat = 999
}

// MARK: - Motion Tokens (§8.1)

enum AppAnimation {
    static let quickSpring = Animation.spring(response: 0.25, dampingFraction: 0.85)
    static let sheetSpring = Animation.spring(response: 0.35, dampingFraction: 0.82)
}

// MARK: - Haptic Feedback Manager (§8.2)

@MainActor
enum HapticManager {
    static var isEnabled: Bool = true

    static func numpadTap() {
        guard isEnabled else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func selection() {
        guard isEnabled else { return }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func mediumImpact() {
        guard isEnabled else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func success() {
        guard isEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        guard isEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    static func error() {
        guard isEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
}
