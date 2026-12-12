import Foundation
import SwiftUI

struct UndoToastPayload: Equatable, Identifiable {
    let id = UUID()
    let message: String
    let deletedTransactionSnapshot: DeletedTransactionSnapshot

    static func == (lhs: UndoToastPayload, rhs: UndoToastPayload) -> Bool {
        lhs.id == rhs.id
    }
}

struct DeletedTransactionSnapshot {
    let type: TransactionType
    let amount: Decimal
    let exchangeRate: Decimal
    let date: Date
    let note: String?
    let wallet: Wallet?
    let toWallet: Wallet?
    let category: Category?
    let tags: [Tag]
    let receiptImageData: Data?
}

@MainActor
@Observable
final class AppState {
    var selectedTab: MainTab = .dashboard
    var showingQuickEntry: Bool = false
    var quickEntryPresetCategoryId: UUID? = nil

    // User preferences persisted via UserDefaults
    var isPrivacyMode: Bool {
        didSet { UserDefaults.standard.set(isPrivacyMode, forKey: "pref.privacyMode") }
    }
    var isBiometricLockEnabled: Bool {
        didSet { UserDefaults.standard.set(isBiometricLockEnabled, forKey: "pref.biometricLock") }
    }
    var cycleStartDay: Int {
        didSet { UserDefaults.standard.set(cycleStartDay, forKey: "pref.cycleStartDay") }
    }
    var hapticsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(hapticsEnabled, forKey: "pref.hapticsEnabled")
            HapticManager.isEnabled = hapticsEnabled
        }
    }
    var autoSaveOnCategoryTap: Bool {
        didSet { UserDefaults.standard.set(autoSaveOnCategoryTap, forKey: "pref.autoSaveOnCategoryTap") }
    }
    var appearance: AppAppearance {
        didSet { UserDefaults.standard.set(appearance.rawValue, forKey: "pref.appearance") }
    }
    var language: AppLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: "pref.language") }
    }
    var lastUsedWalletId: UUID? {
        didSet { UserDefaults.standard.set(lastUsedWalletId?.uuidString, forKey: "pref.lastUsedWalletId") }
    }

    // Security & Toast runtime state
    var isUnlocked: Bool = true
    var activeUndoToast: UndoToastPayload? = nil
    private var undoDismissTask: Task<Void, Never>?

    init() {
        let defaults = UserDefaults.standard
        self.isPrivacyMode = defaults.bool(forKey: "pref.privacyMode")
        self.isBiometricLockEnabled = defaults.bool(forKey: "pref.biometricLock")
        let savedCycleDay = defaults.integer(forKey: "pref.cycleStartDay")
        self.cycleStartDay = (1...28).contains(savedCycleDay) ? savedCycleDay : 1
        let hasHapticsKey = defaults.object(forKey: "pref.hapticsEnabled") != nil
        self.hapticsEnabled = hasHapticsKey ? defaults.bool(forKey: "pref.hapticsEnabled") : true
        self.autoSaveOnCategoryTap = defaults.bool(forKey: "pref.autoSaveOnCategoryTap")
        self.appearance = AppAppearance(rawValue: defaults.string(forKey: "pref.appearance") ?? "") ?? .system
        self.language = AppLanguage(rawValue: defaults.string(forKey: "pref.language") ?? "") ?? .vietnamese
        if let rawId = defaults.string(forKey: "pref.lastUsedWalletId") {
            self.lastUsedWalletId = UUID(uuidString: rawId)
        }
        HapticManager.isEnabled = self.hapticsEnabled
        self.isUnlocked = !self.isBiometricLockEnabled
    }

    func t(_ vi: String, en: String) -> String {
        language == .english ? en : vi
    }

    func togglePrivacyMode() {
        HapticManager.selection()
        withAnimation(AppAnimation.quickSpring) {
            isPrivacyMode.toggle()
        }
    }

    func showUndoToast(message: String, snapshot: DeletedTransactionSnapshot) {
        undoDismissTask?.cancel()
        withAnimation(AppAnimation.sheetSpring) {
            activeUndoToast = UndoToastPayload(
                message: message,
                deletedTransactionSnapshot: snapshot
            )
        }
        undoDismissTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            withAnimation(AppAnimation.quickSpring) {
                self?.activeUndoToast = nil
            }
        }
    }

    func dismissUndoToast() {
        undoDismissTask?.cancel()
        withAnimation(AppAnimation.quickSpring) {
            activeUndoToast = nil
        }
    }
}
