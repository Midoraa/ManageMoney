import SwiftData
import SwiftUI

struct MainTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(AppState.self) private var appState
    @Namespace private var tabSelectionNamespace

    var body: some View {
        @Bindable var state = appState

        ZStack(alignment: .bottom) {
            Group {
                switch appState.selectedTab {
                case .dashboard:
                    DashboardView()
                case .transactions:
                    TransactionsView()
                case .budgets:
                    BudgetsTabView()
                case .analytics:
                    AnalyticsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack(spacing: AppSpacing.sm) {
                if let toast = appState.activeUndoToast {
                    UndoToastView(message: toast.message) {
                        restoreDeletedTransaction(toast.deletedTransactionSnapshot)
                        appState.dismissUndoToast()
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                floatingLiquidTabBar
            }
            .padding(.bottom, 6)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .sheet(isPresented: $state.showingQuickEntry) {
            QuickEntrySheet()
                .fullBottomSheet()
        }
    }

    // MARK: - Apple Liquid Glass Floating Tab Capsule + Detached (+) Orb

    private var floatingLiquidTabBar: some View {
        HStack(spacing: AppSpacing.sm) {
            // Floating Glass Pill chứa 4 tab chính với hiệu ứng trượt mượt
            HStack(spacing: 2) {
                ForEach(MainTab.allCases, id: \.rawValue) { tab in
                    tabPillItem(tab)
                }
            }
            .padding(5)
            .frame(height: 60)
            .liquidGlassCapsule(material: .regularMaterial)

            // Floating Liquid Glass (+) Orb nổi bật bên phải (tối ưu ngón cái)
            Button {
                HapticManager.mediumImpact()
                appState.showingQuickEntry = true
            } label: {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "#3B82F6"), Color(hex: "#1D4ED8")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 58, height: 58)
                        .overlay(
                            Circle()
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.75), Color.white.opacity(0.12)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 1.2
                                )
                        )
                        .shadow(color: AppColors.brandPrimary.opacity(0.42), radius: 14, x: 0, y: 6)

                    Image(systemName: "plus")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Thêm giao dịch nhanh")
        }
        .padding(.horizontal, AppSpacing.md)
    }

    private func tabPillItem(_ tab: MainTab) -> some View {
        let isSelected = appState.selectedTab == tab
        return Button {
            if appState.selectedTab != tab {
                HapticManager.selection()
                withAnimation(AppAnimation.liquidSpring) {
                    appState.selectedTab = tab
                }
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: tab.icon)
                    .font(.system(size: 19, weight: isSelected ? .semibold : .regular))
                Text(tab.title)
                    .font(AppTypography.micro)
                    .lineLimit(1)
            }
            .foregroundStyle(isSelected ? AppColors.brandPrimary : AppColors.textSecondary)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background {
                if isSelected {
                    Capsule()
                        .fill(
                            colorScheme == .dark
                                ? Color.white.opacity(0.14)
                                : Color.white.opacity(0.82)
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(
                                    Color.white.opacity(colorScheme == .dark ? 0.22 : 0.95),
                                    lineWidth: 0.8
                                )
                        )
                        .shadow(color: Color.black.opacity(0.06), radius: 6, x: 0, y: 2)
                        .matchedGeometryEffect(id: "ACTIVE_TAB_GLASS_PILL", in: tabSelectionNamespace)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func restoreDeletedTransaction(_ s: DeletedTransactionSnapshot) {
        let restored = Transaction(
            type: s.type,
            amount: s.amount,
            exchangeRate: s.exchangeRate,
            date: s.date,
            note: s.note,
            wallet: s.wallet,
            toWallet: s.toWallet,
            category: s.category,
            tags: s.tags,
            receiptImageData: s.receiptImageData
        )
        modelContext.insert(restored)
        try? modelContext.save()
        HapticManager.success()
    }
}
