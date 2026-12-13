import CloudKit
import CoreData
import Foundation
import Network
import SwiftData

// MARK: - Apple CloudKit & App Group Constants

enum CloudSyncConfig {
    static let appGroupIdentifier = "group.com.hope.managemoney"
    static let cloudKitContainerIdentifier = "iCloud.com.hope.managemoney"
    static let seedFlagKVSKey = "sync.hasSeededDefaults_v1"
    static let trashRetentionDays = 30
}

// MARK: - iCloud Account & Sync Status

enum CloudSyncStatus: Equatable {
    case syncing
    case available
    case noAccount
    case restricted
    case temporarilyUnavailable
    case offline
    case localOnly

    func localizedTitle(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.syncing, .vietnamese): return "Đang đồng bộ iCloud..."
        case (.syncing, .english): return "Syncing with iCloud..."
        case (.available, .vietnamese): return "Đã bật & Đang đồng bộ"
        case (.available, .english): return "Active & Synced"
        case (.noAccount, .vietnamese): return "Chưa đăng nhập iCloud"
        case (.noAccount, .english): return "Not Signed In to iCloud"
        case (.restricted, .vietnamese): return "iCloud bị hạn chế"
        case (.restricted, .english): return "iCloud Restricted"
        case (.temporarilyUnavailable, .vietnamese): return "iCloud tạm gián đoạn"
        case (.temporarilyUnavailable, .english): return "iCloud Temporarily Unavailable"
        case (.offline, .vietnamese): return "Đang ngoại tuyến (Offline-first)"
        case (.offline, .english): return "Offline (Queued for Sync)"
        case (.localOnly, .vietnamese): return "Chế độ cục bộ (Chưa bật CloudKit)"
        case (.localOnly, .english): return "Local Only (CloudKit Disabled)"
        }
    }

    func localizedDetail(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.available, .vietnamese), (.syncing, .vietnamese):
            return "Dữ liệu tự động đồng nhất giữa iPhone và iPad qua iCloud Private Database."
        case (.available, .english), (.syncing, .english):
            return "Data stays automatically synchronized across iPhone and iPad via your private iCloud database."
        case (.noAccount, .vietnamese):
            return "Mở Cài đặt thiết bị → Apple ID → iCloud và bật iCloud Drive để đồng bộ đa thiết bị."
        case (.noAccount, .english):
            return "Open Settings → Apple ID → iCloud and enable iCloud Drive to sync across devices."
        case (.offline, .vietnamese):
            return "Mọi giao dịch được lưu an toàn trên máy và sẽ tự động đồng bộ ngay khi có mạng."
        case (.offline, .english):
            return "All transactions are saved safely on-device and will sync automatically when back online."
        case (.localOnly, .vietnamese):
            return "Cần chứng chỉ Apple Developer Program có iCloud CloudKit để đồng bộ giữa các máy."
        case (.localOnly, .english):
            return "Requires an Apple Developer Program signing team with iCloud CloudKit enabled."
        case (.restricted, .vietnamese), (.temporarilyUnavailable, .vietnamese):
            return "Dữ liệu vẫn hoạt động bình thường trên máy và sẽ thử đồng bộ lại tự động."
        case (.restricted, .english), (.temporarilyUnavailable, .english):
            return "App continues working normally on-device and will retry syncing automatically."
        }
    }

    var symbolName: String {
        switch self {
        case .available, .syncing: return "checkmark.icloud.fill"
        case .offline: return "icloud.slash"
        case .noAccount, .restricted, .temporarilyUnavailable: return "exclamationmark.icloud"
        case .localOnly: return "internaldrive"
        }
    }
}

// MARK: - Cloud Sync Monitor (Apple CloudKit + NWPathMonitor + Remote Change)

@MainActor
@Observable
final class CloudSyncMonitor {
    var status: CloudSyncStatus = .localOnly
    var lastSyncedAt: Date? = nil
    var isCloudKitActive: Bool = false

    private let pathMonitor = NWPathMonitor()
    private let monitorQueue = DispatchQueue(label: "com.hope.managemoney.network-monitor")
    private var isNetworkConnected: Bool = true
    private var modelContext: ModelContext?
    private var remoteChangeObserver: NSObjectProtocol?
    private var cloudKitEventObserver: NSObjectProtocol?
    private var accountChangeObserver: NSObjectProtocol?

    init() {
        pathMonitor.pathUpdateHandler = { [weak self] path in
            let connected = (path.status == .satisfied)
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isNetworkConnected = connected
                await self.refreshAccountStatus()
            }
        }
        pathMonitor.start(queue: monitorQueue)
    }

    func start(isCloudKitActive: Bool, modelContext: ModelContext) {
        self.isCloudKitActive = isCloudKitActive
        self.modelContext = modelContext

        if !isCloudKitActive {
            self.status = .localOnly
            return
        }

        // Lắng nghe thông báo đồng bộ dữ liệu từ iPhone/iPad khác của Apple CoreData/SwiftData
        remoteChangeObserver = NotificationCenter.default.addObserver(
            forName: .NSPersistentStoreRemoteChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.lastSyncedAt = .now
                if let context = self.modelContext {
                    DataDeduplicator.runIfNeeded(context: context)
                }
            }
        }

        // Lắng nghe tiến trình Export/Import của NSPersistentCloudKitContainer
        cloudKitEventObserver = NotificationCenter.default.addObserver(
            forName: NSPersistentCloudKitContainer.eventChangedNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let event = notification.userInfo?[NSPersistentCloudKitContainer.eventNotificationUserInfoKey]
                as? NSPersistentCloudKitContainer.Event else { return }
            let isInProgress = (event.endDate == nil)
            let succeeded = event.succeeded
            let completedAt = event.endDate
            Task { @MainActor [weak self] in
                guard let self else { return }
                if isInProgress {
                    self.status = .syncing
                } else if succeeded {
                    self.lastSyncedAt = completedAt ?? .now
                    self.status = self.isNetworkConnected ? .available : .offline
                }
            }
        }

        // Lắng nghe thay đổi tài khoản iCloud trên thiết bị
        accountChangeObserver = NotificationCenter.default.addObserver(
            forName: .CKAccountChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.refreshAccountStatus()
            }
        }

        Task {
            await refreshAccountStatus()
        }
    }

    func refreshAccountStatus() async {
        guard isCloudKitActive else {
            status = .localOnly
            return
        }
        guard isNetworkConnected else {
            status = .offline
            return
        }
        do {
            let container = CKContainer(identifier: CloudSyncConfig.cloudKitContainerIdentifier)
            let accountStatus = try await container.accountStatus()
            switch accountStatus {
            case .available:
                status = .available
                if lastSyncedAt == nil {
                    lastSyncedAt = .now
                }
            case .noAccount:
                status = .noAccount
            case .restricted:
                status = .restricted
            case .temporarilyUnavailable, .couldNotDetermine:
                status = .temporarilyUnavailable
            @unknown default:
                status = .temporarilyUnavailable
            }
        } catch {
            status = .temporarilyUnavailable
        }
    }
}

// MARK: - Idempotent Multi-Device Deduplicator & 30-Day Trash Cleanup

@MainActor
enum DataDeduplicator {
    /// Chạy an toàn sau mỗi lần CloudKit tải dữ liệu từ thiết bị khác hoặc khi mở ứng dụng
    static func runIfNeeded(context: ModelContext) {
        var didMutate = false

        if deduplicateWallets(context: context) { didMutate = true }
        if deduplicateSystemCategories(context: context) { didMutate = true }
        if deduplicateRecurringTransactions(context: context) { didMutate = true }
        if purgeExpiredSoftDeletedTransactions(context: context) { didMutate = true }

        if didMutate {
            try? context.save()
        }
    }

    /// Gộp các ví mặc định bị trùng ID khi 2 thiết bị khởi tạo offline song song
    @discardableResult
    private static func deduplicateWallets(context: ModelContext) -> Bool {
        guard let wallets = try? context.fetch(FetchDescriptor<Wallet>(sortBy: [SortDescriptor(\.sortOrder)])),
              wallets.count > 1 else { return false }

        var canonicalById: [UUID: Wallet] = [:]
        var changed = false

        for wallet in wallets {
            if let canonical = canonicalById[wallet.id] {
                for tx in wallet.outgoingTransactions ?? [] {
                    tx.wallet = canonical
                }
                for tx in wallet.incomingTransfers ?? [] {
                    tx.toWallet = canonical
                }
                for rule in wallet.recurringRules ?? [] {
                    rule.wallet = canonical
                }
                context.delete(wallet)
                changed = true
            } else {
                canonicalById[wallet.id] = wallet
            }
        }
        return changed
    }

    /// Gộp các danh mục hệ thống trùng ID hoặc trùng (isSystem + name + typeRaw)
    @discardableResult
    private static func deduplicateSystemCategories(context: ModelContext) -> Bool {
        guard let categories = try? context.fetch(FetchDescriptor<Category>(sortBy: [SortDescriptor(\.sortOrder)])),
              categories.count > 1 else { return false }

        var canonicalByKey: [String: Category] = [:]
        var changed = false

        for cat in categories {
            let key = cat.isSystem
                ? "sys|\(cat.typeRaw)|\(cat.name.lowercased())"
                : "id|\(cat.id.uuidString)"

            if let canonical = canonicalByKey[key] {
                for tx in cat.transactions ?? [] {
                    tx.category = canonical
                }
                for budget in cat.budgets ?? [] {
                    budget.category = canonical
                }
                for rule in cat.recurringRules ?? [] {
                    rule.category = canonical
                }
                for child in cat.children ?? [] {
                    child.parent = canonical
                }
                context.delete(cat)
                changed = true
            } else {
                canonicalByKey[key] = cat
            }
        }
        return changed
    }

    /// Chống nhân đôi giao dịch định kỳ sinh ra đồng thời trên 2 thiết bị trong cùng 1 ngày chu kỳ
    @discardableResult
    private static func deduplicateRecurringTransactions(context: ModelContext) -> Bool {
        guard let allTx = try? context.fetch(FetchDescriptor<Transaction>(sortBy: [SortDescriptor(\.createdAt)])) else {
            return false
        }

        let calendar = Calendar.current
        var seenRuleDayKeys: Set<String> = []
        var changed = false

        for tx in allTx where !tx.isSoftDeleted {
            guard let ruleId = tx.recurringRule?.id else { continue }
            let dayStart = calendar.startOfDay(for: tx.date)
            let key = "\(ruleId.uuidString)|\(Int(dayStart.timeIntervalSince1970))"

            if seenRuleDayKeys.contains(key) {
                tx.deletedAt = .now
                tx.updatedAt = .now
                changed = true
            } else {
                seenRuleDayKeys.insert(key)
            }
        }
        return changed
    }

    /// Dọn sạch vĩnh viễn các giao dịch đã xóa mềm quá 30 ngày
    @discardableResult
    static func purgeExpiredSoftDeletedTransactions(context: ModelContext, now: Date = .now) -> Bool {
        guard let cutoff = Calendar.current.date(byAdding: .day, value: -CloudSyncConfig.trashRetentionDays, to: now),
              let allTx = try? context.fetch(FetchDescriptor<Transaction>()) else {
            return false
        }

        var changed = false
        for tx in allTx {
            if let deletedAt = tx.deletedAt, deletedAt < cutoff {
                context.delete(tx)
                changed = true
            }
        }
        return changed
    }
}
