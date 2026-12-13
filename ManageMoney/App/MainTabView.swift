import SwiftData
import SwiftUI

struct MainTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    private var tabSelection: Binding<MainTab> {
        Binding(
            get: { appState.selectedTab },
            set: { newTab in
                if appState.selectedTab != newTab {
                    HapticManager.selection()
                    appState.selectedTab = newTab
                }
            }
        )
    }

    var body: some View {
        @Bindable var state = appState

        TabView(selection: tabSelection) {
            DashboardView()
                .tabItem {
                    Label(MainTab.dashboard.title(for: appState.language), systemImage: MainTab.dashboard.icon)
                }
                .tag(MainTab.dashboard)

            TransactionsView()
                .tabItem {
                    Label(MainTab.transactions.title(for: appState.language), systemImage: MainTab.transactions.icon)
                }
                .tag(MainTab.transactions)

            BudgetsTabView()
                .tabItem {
                    Label(MainTab.budgets.title(for: appState.language), systemImage: MainTab.budgets.icon)
                }
                .tag(MainTab.budgets)

            AnalyticsView()
                .tabItem {
                    Label(MainTab.analytics.title(for: appState.language), systemImage: MainTab.analytics.icon)
                }
                .tag(MainTab.analytics)
        }
        .tint(AppColors.brandPrimary)
        .overlay(alignment: .top) {
            if let toast = appState.activeUndoToast {
                UndoToastView(message: toast.message) {
                    restoreDeletedTransaction(toast.deletedTransactionSnapshot)
                    appState.dismissUndoToast()
                }
                .padding(.top, AppSpacing.xs)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $state.showingQuickEntry) {
            QuickEntrySheet()
                .fullBottomSheet()
        }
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
