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
    let id: UUID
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
    private enum PrefKey {
        // Cài đặt cục bộ theo từng thiết bị (UserDefaults.standard)
        static let privacyMode = "pref.privacyMode"
        static let biometricLock = "pref.biometricLock"
        static let hapticsEnabled = "pref.hapticsEnabled"
        static let lastUsedWalletId = "pref.lastUsedWalletId"

        // Cài đặt dùng chung đồng bộ tức thì iPhone ↔ iPad (NSUbiquitousKeyValueStore + cache UserDefaults)
        static let cycleStartDay = "pref.cycleStartDay"
        static let autoSaveOnCategoryTap = "pref.autoSaveOnCategoryTap"
        static let appearance = "pref.appearance"
        static let language = "pref.language"
    }

    var selectedTab: MainTab = .dashboard
    var showingQuickEntry: Bool = false
    var quickEntryPresetCategoryId: UUID? = nil

    // MARK: - Device-Local Preferences (không đồng bộ iCloud)

    var isPrivacyMode: Bool {
        didSet { UserDefaults.standard.set(isPrivacyMode, forKey: PrefKey.privacyMode) }
    }
    var isBiometricLockEnabled: Bool {
        didSet { UserDefaults.standard.set(isBiometricLockEnabled, forKey: PrefKey.biometricLock) }
    }
    var hapticsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(hapticsEnabled, forKey: PrefKey.hapticsEnabled)
            HapticManager.isEnabled = hapticsEnabled
        }
    }
    var lastUsedWalletId: UUID? {
        didSet { UserDefaults.standard.set(lastUsedWalletId?.uuidString, forKey: PrefKey.lastUsedWalletId) }
    }

    // MARK: - iCloud-Synced Preferences (NSUbiquitousKeyValueStore)

    private var isApplyingCloudKVS = false

    var cycleStartDay: Int {
        didSet {
            UserDefaults.standard.set(cycleStartDay, forKey: PrefKey.cycleStartDay)
            guard !isApplyingCloudKVS else { return }
            kvs.set(Int64(cycleStartDay), forKey: PrefKey.cycleStartDay)
            kvs.synchronize()
        }
    }
    var autoSaveOnCategoryTap: Bool {
        didSet {
            UserDefaults.standard.set(autoSaveOnCategoryTap, forKey: PrefKey.autoSaveOnCategoryTap)
            guard !isApplyingCloudKVS else { return }
            kvs.set(autoSaveOnCategoryTap, forKey: PrefKey.autoSaveOnCategoryTap)
            kvs.synchronize()
        }
    }
    var appearance: AppAppearance {
        didSet {
            UserDefaults.standard.set(appearance.rawValue, forKey: PrefKey.appearance)
            guard !isApplyingCloudKVS else { return }
            kvs.set(appearance.rawValue, forKey: PrefKey.appearance)
            kvs.synchronize()
        }
    }
    var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: PrefKey.language)
            guard !isApplyingCloudKVS else { return }
            kvs.set(language.rawValue, forKey: PrefKey.language)
            kvs.synchronize()
        }
    }

    // MARK: - Cloud Sync & Runtime State

    let syncMonitor = CloudSyncMonitor()
    var isUnlocked: Bool = true
    var activeUndoToast: UndoToastPayload? = nil
    private var undoDismissTask: Task<Void, Never>?
    private let kvs = NSUbiquitousKeyValueStore.default
    private var kvsObserver: NSObjectProtocol?

    init() {
        let defaults = UserDefaults.standard
        let cloudKVS = NSUbiquitousKeyValueStore.default
        cloudKVS.synchronize()

        // 1. Đọc cài đặt cục bộ theo thiết bị
        self.isPrivacyMode = defaults.bool(forKey: PrefKey.privacyMode)
        self.isBiometricLockEnabled = defaults.bool(forKey: PrefKey.biometricLock)
        let hasHapticsKey = defaults.object(forKey: PrefKey.hapticsEnabled) != nil
        self.hapticsEnabled = hasHapticsKey ? defaults.bool(forKey: PrefKey.hapticsEnabled) : true
        if let rawId = defaults.string(forKey: PrefKey.lastUsedWalletId) {
            self.lastUsedWalletId = UUID(uuidString: rawId)
        }

        // 2. Đọc cài đặt dùng chung (ưu tiên giá trị đồng bộ từ iCloud KVS nếu có)
        let cloudCycleDay = Int(cloudKVS.longLong(forKey: PrefKey.cycleStartDay))
        let localCycleDay = defaults.integer(forKey: PrefKey.cycleStartDay)
        if (1...28).contains(cloudCycleDay) {
            self.cycleStartDay = cloudCycleDay
        } else if (1...28).contains(localCycleDay) {
            self.cycleStartDay = localCycleDay
        } else {
            self.cycleStartDay = 1
        }

        if cloudKVS.object(forKey: PrefKey.autoSaveOnCategoryTap) != nil {
            self.autoSaveOnCategoryTap = cloudKVS.bool(forKey: PrefKey.autoSaveOnCategoryTap)
        } else {
            self.autoSaveOnCategoryTap = defaults.bool(forKey: PrefKey.autoSaveOnCategoryTap)
        }

        let appearanceRaw = cloudKVS.string(forKey: PrefKey.appearance) ?? defaults.string(forKey: PrefKey.appearance) ?? ""
        self.appearance = AppAppearance(rawValue: appearanceRaw) ?? .system

        let languageRaw = cloudKVS.string(forKey: PrefKey.language) ?? defaults.string(forKey: PrefKey.language) ?? ""
        self.language = AppLanguage(rawValue: languageRaw) ?? .vietnamese

        HapticManager.isEnabled = self.hapticsEnabled
        self.isUnlocked = !self.isBiometricLockEnabled

        // 3. Lắng nghe thay đổi cài đặt tức thì từ iPhone / iPad khác qua iCloud Key-Value Store
        kvsObserver = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: cloudKVS,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.reloadSyncedPreferencesFromCloud()
            }
        }
    }

    private func reloadSyncedPreferencesFromCloud() {
        isApplyingCloudKVS = true
        defer { isApplyingCloudKVS = false }

        let cloudCycleDay = Int(kvs.longLong(forKey: PrefKey.cycleStartDay))
        if (1...28).contains(cloudCycleDay), cycleStartDay != cloudCycleDay {
            cycleStartDay = cloudCycleDay
        }

        if kvs.object(forKey: PrefKey.autoSaveOnCategoryTap) != nil {
            let cloudAutoSave = kvs.bool(forKey: PrefKey.autoSaveOnCategoryTap)
            if autoSaveOnCategoryTap != cloudAutoSave {
                autoSaveOnCategoryTap = cloudAutoSave
            }
        }

        if let rawAppearance = kvs.string(forKey: PrefKey.appearance),
           let parsed = AppAppearance(rawValue: rawAppearance),
           appearance != parsed {
            appearance = parsed
        }

        if let rawLang = kvs.string(forKey: PrefKey.language),
           let parsed = AppLanguage(rawValue: rawLang),
           language != parsed {
            language = parsed
        }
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
