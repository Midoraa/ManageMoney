import SwiftData
import SwiftUI

@main
struct ManageMoneyApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var appState = AppState()
    @State private var isBlurredForPrivacy = false

    private let storeBootstrap: (container: ModelContainer, isCloudKitActive: Bool) = {
        let schema = Schema([
            Wallet.self,
            Category.self,
            Transaction.self,
            Tag.self,
            Budget.self,
            RecurringRule.self,
            SavingsGoal.self
        ])

        // Ưu tiên khởi tạo SwiftData + Apple iCloud CloudKit Private Database + App Group
        let cloudConfig = ModelConfiguration(
            "ManageMoney",
            schema: schema,
            isStoredInMemoryOnly: false,
            groupContainer: .identifier(CloudSyncConfig.appGroupIdentifier),
            cloudKitDatabase: .private(CloudSyncConfig.cloudKitContainerIdentifier)
        )

        if let cloudContainer = try? ModelContainer(for: schema, configurations: [cloudConfig]) {
            return (cloudContainer, true)
        }

        // Fallback an toàn về Local SwiftData khi chạy Simulator hoặc chưa có chứng chỉ CloudKit
        let localConfig = ModelConfiguration(
            "ManageMoney",
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .none
        )
        do {
            return (try ModelContainer(for: schema, configurations: [localConfig]), false)
        } catch {
            fatalError("Không thể khởi tạo SwiftData ModelContainer: \(error)")
        }
    }()

    private var sharedModelContainer: ModelContainer {
        storeBootstrap.container
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                MainTabView()
                    .environment(appState)
                    .blur(radius: isBlurredForPrivacy || !appState.isUnlocked ? 14 : 0)

                if !appState.isUnlocked {
                    lockScreenOverlay
                }
            }
            .preferredColorScheme(appState.appearance.colorScheme)
            .environment(\.locale, appState.language.locale)
            .onAppear {
                let mainContext = sharedModelContainer.mainContext
                appState.syncMonitor.start(
                    isCloudKitActive: storeBootstrap.isCloudKitActive,
                    modelContext: mainContext
                )
                DataSeeder.seedIfNeeded(
                    context: mainContext,
                    isCloudKitActive: storeBootstrap.isCloudKitActive
                )
                DataDeduplicator.runIfNeeded(context: mainContext)
                NotificationService.requestPermission()
                if appState.isBiometricLockEnabled && !appState.isUnlocked {
                    Task {
                        appState.isUnlocked = await SecurityService.authenticate()
                    }
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                switch newPhase {
                case .inactive, .background:
                    if appState.isBiometricLockEnabled {
                        isBlurredForPrivacy = true
                        appState.isUnlocked = false
                    }
                case .active:
                    isBlurredForPrivacy = false
                    if appState.isBiometricLockEnabled && !appState.isUnlocked {
                        Task {
                            appState.isUnlocked = await SecurityService.authenticate()
                        }
                    }
                @unknown default:
                    break
                }
            }
            .onOpenURL { url in
                // Hỗ trợ deep link từ Widget / Control Center: managemoney://quick-add
                if url.host == "quick-add" {
                    appState.showingQuickEntry = true
                }
            }
        }
        .modelContainer(sharedModelContainer)
    }

    private var lockScreenOverlay: some View {
        ZStack {
            LiquidBackdropView()
                .opacity(0.92)

            AppCard(padding: AppSpacing.xl) {
                VStack(spacing: AppSpacing.lg) {
                    CategoryIconBadge(
                        iconName: "lock.shield.fill",
                        colorHex: "#2563EB",
                        diameter: 72,
                        iconSize: 34
                    )

                    VStack(spacing: AppSpacing.xs) {
                        Text(appState.t("ManageMoney đã khóa", en: "ManageMoney Locked"))
                            .font(AppTypography.screenTitle)
                            .foregroundStyle(AppColors.textPrimary)

                        Text(appState.t(
                            "Xác thực bằng Face ID để tiếp tục xem dữ liệu tài chính.",
                            en: "Authenticate with Face ID to access your financial data."
                        ))
                            .font(AppTypography.subhead)
                            .foregroundStyle(AppColors.textSecondary)
                            .multilineTextAlignment(.center)
                    }

                    Button(appState.t("Mở khóa bằng Face ID", en: "Unlock with Face ID")) {
                        Task {
                            appState.isUnlocked = await SecurityService.authenticate()
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
            }
            .padding(.horizontal, AppSpacing.xl)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
