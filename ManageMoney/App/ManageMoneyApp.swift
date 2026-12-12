import SwiftData
import SwiftUI

@main
struct ManageMoneyApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var appState = AppState()
    @State private var isBlurredForPrivacy = false

    let sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Wallet.self,
            Category.self,
            Transaction.self,
            Tag.self,
            Budget.self,
            RecurringRule.self,
            SavingsGoal.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Không thể khởi tạo SwiftData ModelContainer: \(error)")
        }
    }()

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
            .onAppear {
                DataSeeder.seedIfNeeded(context: sharedModelContainer.mainContext)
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
        VStack(spacing: AppSpacing.lg) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 56))
                .foregroundStyle(AppColors.brandPrimary)

            Text("ManageMoney đã khóa")
                .font(AppTypography.screenTitle)
                .foregroundStyle(AppColors.textPrimary)

            Text("Xác thực bằng Face ID để tiếp tục xem dữ liệu tài chính.")
                .font(AppTypography.subhead)
                .foregroundStyle(AppColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, AppSpacing.xl)

            Button("Mở khóa bằng Face ID") {
                Task {
                    appState.isUnlocked = await SecurityService.authenticate()
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .frame(maxWidth: 260)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.bgCanvas.opacity(0.95))
    }
}
