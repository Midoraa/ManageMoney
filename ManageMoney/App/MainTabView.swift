import SwiftData
import SwiftUI

struct MainTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    private let quickAddTabTag = 99

    private var tabSelection: Binding<Int> {
        Binding(
            get: { appState.selectedTab.rawValue },
            set: { newValue in
                if newValue == quickAddTabTag {
                    HapticManager.mediumImpact()
                    appState.showingQuickEntry = true
                } else if let tab = MainTab(rawValue: newValue) {
                    if appState.selectedTab != tab {
                        HapticManager.selection()
                        appState.selectedTab = tab
                    }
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
                .tag(MainTab.dashboard.rawValue)

            TransactionsView()
                .tabItem {
                    Label(MainTab.transactions.title(for: appState.language), systemImage: MainTab.transactions.icon)
                }
                .tag(MainTab.transactions.rawValue)

            Color.clear
                .tabItem {
                    Label(appState.t("Thêm", en: "Add"), systemImage: "plus.circle.fill")
                }
                .tag(quickAddTabTag)

            BudgetsTabView()
                .tabItem {
                    Label(MainTab.budgets.title(for: appState.language), systemImage: MainTab.budgets.icon)
                }
                .tag(MainTab.budgets.rawValue)

            AnalyticsView()
                .tabItem {
                    Label(MainTab.analytics.title(for: appState.language), systemImage: MainTab.analytics.icon)
                }
                .tag(MainTab.analytics.rawValue)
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
