import SwiftUI

/// Quy chuẩn thích ứng cho màn hình gập (Folded Compact vs Unfolded Regular / Wide)
enum AdaptiveBreakpoint {
    /// Ngưỡng chiều rộng để chuyển sang bố cục 2 cột / chia đôi màn hình khi mở gập
    static let expandedWidth: CGFloat = 600
    /// Chiều rộng tối đa dễ đọc để nội dung không bị kéo giãn quá mức
    static let maxReadableWidth: CGFloat = 1040
}

struct AdaptiveLayoutMetrics {
    let width: CGFloat
    let horizontalSizeClass: UserInterfaceSizeClass?

    var isExpanded: Bool {
        horizontalSizeClass == .regular || width >= AdaptiveBreakpoint.expandedWidth
    }

    var horizontalPadding: CGFloat {
        isExpanded ? AppSpacing.xl : AppSpacing.md
    }

    var columnSpacing: CGFloat {
        isExpanded ? AppSpacing.lg : AppSpacing.md
    }

    /// Số cột tự động cho lưới thẻ (1 cột khi gập, 2 cột khi mở gập)
    var gridColumns: [GridItem] {
        if isExpanded {
            return [
                GridItem(.flexible(), spacing: AppSpacing.md),
                GridItem(.flexible(), spacing: AppSpacing.md)
            ]
        } else {
            return [GridItem(.flexible())]
        }
    }
}

/// Container tự đo kích thước cửa sổ trực tiếp khi người dùng gập/mở màn hình hoặc chia đôi đa nhiệm
struct AdaptiveReader<Content: View>: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @ViewBuilder let content: (AdaptiveLayoutMetrics) -> Content

    var body: some View {
        GeometryReader { proxy in
            let metrics = AdaptiveLayoutMetrics(
                width: proxy.size.width,
                horizontalSizeClass: horizontalSizeClass
            )
            content(metrics)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }
}
