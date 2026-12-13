import SwiftData
import SwiftUI

struct MainTabView: View {
    private enum TabSlot: Hashable {
        case main(MainTab)
        case quickAdd
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    @State private var activeSlot: TabSlot = .main(.dashboard)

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

        Group {
            #if compiler(>=6.2)
            if #available(iOS 26.0, *) {
                liquidGlassTabView
            } else {
                legacyTabView
            }
            #else
            legacyTabView
            #endif
        }
        .tint(AppColors.brandPrimary)
        .onAppear {
            activeSlot = .main(appState.selectedTab)
        }
        .onChange(of: appState.selectedTab) { _, newTab in
            let expected = TabSlot.main(newTab)
            if activeSlot != expected {
                activeSlot = expected
            }
        }
        .onChange(of: state.showingQuickEntry) { _, isShowing in
            if !isShowing && activeSlot == .quickAdd {
                activeSlot = .main(appState.selectedTab)
            }
        }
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

    #if compiler(>=6.2)
    /// iOS 26+ Native Apple Liquid Glass TabView với nút (+) tách rời thành orb kính mờ ngay bên phải thanh navbar
    @available(iOS 26.0, *)
    private var liquidGlassTabView: some View {
        TabView(selection: $activeSlot) {
            Tab(MainTab.dashboard.title(for: appState.language), systemImage: MainTab.dashboard.icon, value: TabSlot.main(.dashboard)) {
                DashboardView()
            }

            Tab(MainTab.transactions.title(for: appState.language), systemImage: MainTab.transactions.icon, value: TabSlot.main(.transactions)) {
                TransactionsView()
            }

            Tab(MainTab.budgets.title(for: appState.language), systemImage: MainTab.budgets.icon, value: TabSlot.main(.budgets)) {
                BudgetsTabView()
            }

            Tab(MainTab.analytics.title(for: appState.language), systemImage: MainTab.analytics.icon, value: TabSlot.main(.analytics)) {
                AnalyticsView()
            }

            // Nút (+) tách thành orb Liquid Glass độc lập ngay bên phải thanh Tab Bar chuẩn Apple iOS 26
            Tab(appState.t("Thêm", en: "Add"), systemImage: "plus", value: TabSlot.quickAdd, role: .search) {
                AppColors.bgCanvas.ignoresSafeArea()
            }
        }
        .onChange(of: activeSlot) { oldSlot, newSlot in
            switch newSlot {
            case .main(let tab):
                if appState.selectedTab != tab {
                    HapticManager.selection()
                    appState.selectedTab = tab
                }
            case .quickAdd:
                HapticManager.mediumImpact()
                appState.showingQuickEntry = true
                let returnSlot: TabSlot = (oldSlot == .quickAdd) ? .main(appState.selectedTab) : oldSlot
                // Trả selection về tab trước đó ở tick kế tiếp không animation để UITabBarController đồng bộ 100% và không nháy màn hình
                Task { @MainActor in
                    var tx = SwiftUI.Transaction()
                    tx.disablesAnimations = true
                    withTransaction(tx) {
                        activeSlot = returnSlot
                    }
                }
            }
        }
    }
    #endif

    /// iOS 17–18 fallback TabView (kết hợp QuickAddFloatingButton ở góc dưới phải)
    private var legacyTabView: some View {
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
    }

    private func restoreDeletedTransaction(_ s: DeletedTransactionSnapshot) {
        let targetId = s.id
        var descriptor = FetchDescriptor<Transaction>(predicate: #Predicate { $0.id == targetId })
        descriptor.fetchLimit = 1

        if let softDeleted = try? modelContext.fetch(descriptor).first {
            // Khôi phục trực tiếp bản ghi Soft Delete (giữ nguyên UUID đồng bộ iCloud)
            softDeleted.deletedAt = nil
            softDeleted.updatedAt = .now
        } else {
            let restored = Transaction(
                id: s.id,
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
        }
        try? modelContext.save()
        HapticManager.success()
    }
}
