import SwiftData
import SwiftUI

struct MainTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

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

            VStack(spacing: AppSpacing.xs) {
                if let toast = appState.activeUndoToast {
                    UndoToastView(message: toast.message) {
                        restoreDeletedTransaction(toast.deletedTransactionSnapshot)
                        appState.dismissUndoToast()
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                customTabBar
            }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .sheet(isPresented: $state.showingQuickEntry) {
            QuickEntrySheet()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: - Custom 4-Tab + Center (+) Bar (Tuân thủ §2.1 & bo-rule-giao-dien-ios.md §5)

    private var customTabBar: some View {
        HStack(spacing: 0) {
            tabItem(.dashboard)
            tabItem(.transactions)

            // Center Quick Entry (+) Button
            Button {
                HapticManager.mediumImpact()
                appState.showingQuickEntry = true
            } label: {
                ZStack {
                    Circle()
                        .fill(AppColors.brandPrimary)
                        .frame(width: 52, height: 52)
                        .shadow(color: AppColors.brandPrimary.opacity(0.35), radius: 8, x: 0, y: 4)
                    Image(systemName: "plus")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                }
                .offset(y: -8)
            }
            .frame(maxWidth: .infinity)
            .accessibilityLabel("Thêm giao dịch nhanh")

            tabItem(.budgets)
            tabItem(.analytics)
        }
        .padding(.horizontal, AppSpacing.xs)
        .padding(.top, AppSpacing.xs)
        .padding(.bottom, 6)
        .background(
            AppColors.bgSurface
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(AppColors.borderSubtle)
                        .frame(height: 0.5)
                }
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func tabItem(_ tab: MainTab) -> some View {
        let isSelected = appState.selectedTab == tab
        return Button {
            if appState.selectedTab != tab {
                HapticManager.selection()
                appState.selectedTab = tab
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: tab.icon)
                    .font(.system(size: 21, weight: isSelected ? .semibold : .regular))
                Text(tab.title)
                    .font(AppTypography.micro)
                    .lineLimit(1)
            }
            .foregroundStyle(isSelected ? AppColors.brandPrimary : AppColors.textTertiary)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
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
