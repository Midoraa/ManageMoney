import SwiftUI
import UIKit

// MARK: - Color Tokens (Apple Liquid Glass Edition — Light & Dark Mode)

enum AppColors {
    static let brandPrimary = Color.adaptive(light: "#2563EB", dark: "#3B82F6")
    static let brandAccentLight = Color.adaptive(light: "#60A5FA", dark: "#60A5FA")
    static let brandPrimarySoft = Color.adaptive(light: "#2563EB", lightAlpha: 0.12, dark: "#3B82F6", darkAlpha: 0.22)

    static let bgCanvas = Color.adaptive(light: "#F4F7FC", dark: "#05070D")
    static let bgSurface = Color.adaptive(light: "#FFFFFF", lightAlpha: 0.72, dark: "#1C1C22", darkAlpha: 0.65)
    static let bgSurfaceElevated = Color.adaptive(light: "#FFFFFF", lightAlpha: 0.82, dark: "#26262E", darkAlpha: 0.72)

    static let textPrimary = Color.adaptive(light: "#0F172A", dark: "#F8FAFC")
    static let textSecondary = Color.adaptive(light: "#475569", dark: "#94A3B8")
    static let textTertiary = Color.adaptive(light: "#94A3B8", dark: "#64748B")

    static let borderSubtle = Color.adaptive(light: "#0F172A", lightAlpha: 0.08, dark: "#FFFFFF", darkAlpha: 0.12)
    static let borderElevatedDark = Color.adaptive(light: "#FFFFFF", lightAlpha: 0.75, dark: "#FFFFFF", darkAlpha: 0.16)

    static let income = Color.adaptive(light: "#16A34A", dark: "#22C55E")
    static let expense = Color.adaptive(light: "#DC2626", dark: "#EF4444")
    static let warning = Color.adaptive(light: "#D97706", dark: "#F59E0B")
    static let transfer = Color.adaptive(light: "#0284C7", dark: "#38BDF8")

    /// Specular rim gradient tạo hiệu ứng khúc xạ ánh sáng viền kính Liquid Glass
    static func glassRimGradient(colorScheme: ColorScheme) -> LinearGradient {
        if colorScheme == .dark {
            return LinearGradient(
                colors: [
                    Color.white.opacity(0.32),
                    Color.white.opacity(0.06),
                    Color.white.opacity(0.16)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [
                    Color.white.opacity(0.95),
                    Color.white.opacity(0.28),
                    Color.white.opacity(0.65)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    /// Nền icon danh mục: 14% Light Mode / 22% Dark Mode
    static func categoryBackground(hex: String, colorScheme: ColorScheme) -> Color {
        Color(hex: hex).opacity(colorScheme == .dark ? 0.22 : 0.14)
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

// MARK: - Typography Tokens (§3.1)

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

// MARK: - Corner Radius Tokens (Apple iOS 26 Concentric Squircle — §4.2)

enum AppRadius {
    static let sheet: CGFloat = 32      // Tham chiếu (native sheet tự tính concentric theo thiết bị)
    static let card: CGFloat = 26       // Chuẩn card/container đồng tâm Apple iOS 26
    static let button: CGFloat = 999    // Capsule chuẩn CTA Liquid Glass iOS 26
    static let numpadKey: CGFloat = 16  // Phím số đồng tâm gọn trong sheet
    static let miniCard: CGFloat = 20   // Thẻ ví mini & ô tóm tắt
    static let badge: CGFloat = 10
    static let pill: CGFloat = 999
}

// MARK: - Motion Tokens (§8.1)

enum AppAnimation {
    static let quickSpring = Animation.spring(response: 0.28, dampingFraction: 0.82)
    static let sheetSpring = Animation.spring(response: 0.36, dampingFraction: 0.80)
    static let liquidSpring = Animation.spring(response: 0.38, dampingFraction: 0.76)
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
