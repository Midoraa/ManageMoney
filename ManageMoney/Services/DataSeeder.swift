import Foundation
import SwiftData

@MainActor
enum DataSeeder {
    // Deterministic UUIDs cho dữ liệu mặc định để chống trùng lặp khi nhiều thiết bị iPhone/iPad mở lần đầu song song
    private enum SeedID {
        static let cashWallet = UUID(uuidString: "10000000-0000-4000-8000-000000000001")!
        static let bankWallet = UUID(uuidString: "10000000-0000-4000-8000-000000000002")!
        static let momoWallet = UUID(uuidString: "10000000-0000-4000-8000-000000000003")!

        static let expenseCategories: [UUID] = (1...11).map {
            UUID(uuidString: String(format: "20000000-0000-4000-8000-%012d", $0))!
        }

        static let incomeCategories: [UUID] = (1...5).map {
            UUID(uuidString: String(format: "30000000-0000-4000-8000-%012d", $0))!
        }

        static let totalBudget = UUID(uuidString: "40000000-0000-4000-8000-000000000001")!
        static let foodBudget = UUID(uuidString: "40000000-0000-4000-8000-000000000002")!
    }

    static func seedIfNeeded(context: ModelContext, isCloudKitActive: Bool = false) {
        let existingCategories = (try? context.fetch(FetchDescriptor<Category>())) ?? []
        let existingWallets = (try? context.fetch(FetchDescriptor<Wallet>())) ?? []
        guard existingCategories.isEmpty && existingWallets.isEmpty else { return }

        // Lớp 1 chống trùng lặp: Kiểm tra cờ đồng bộ iCloud Key-Value (nếu thiết bị khác đã seed thì chờ CloudKit kéo về)
        let kvs = NSUbiquitousKeyValueStore.default
        kvs.synchronize()
        if isCloudKitActive && kvs.bool(forKey: CloudSyncConfig.seedFlagKVSKey) {
            return
        }

        // 1. Ví mặc định với Deterministic UUID
        let cashWallet = Wallet(
            id: SeedID.cashWallet,
            name: "Tiền mặt",
            type: .cash,
            initialBalance: 1_500_000,
            iconName: "banknote.fill",
            colorHex: "#16A34A",
            sortOrder: 0
        )
        let bankWallet = Wallet(
            id: SeedID.bankWallet,
            name: "Ngân hàng",
            type: .bank,
            initialBalance: 12_400_000,
            iconName: "building.columns.fill",
            colorHex: "#2563EB",
            sortOrder: 1
        )
        let momoWallet = Wallet(
            id: SeedID.momoWallet,
            name: "Ví MoMo",
            type: .ewallet,
            initialBalance: 1_200_000,
            iconName: "wallet.pass.fill",
            colorHex: "#D946EF",
            sortOrder: 2
        )
        [cashWallet, bankWallet, momoWallet].forEach { context.insert($0) }

        // 2. Danh mục Chi tiêu mặc định
        let expenseSpecs: [(String, String, String)] = [
            ("Ăn uống", "fork.knife", "#EA580C"),
            ("Cà phê", "cup.and.saucer.fill", "#92400E"),
            ("Di chuyển", "fuelpump.fill", "#0284C7"),
            ("Nhà cửa", "house.fill", "#7C3AED"),
            ("Hóa đơn", "bolt.fill", "#D97706"),
            ("Mua sắm", "bag.fill", "#EC4899"),
            ("Giải trí", "gamecontroller.fill", "#6366F1"),
            ("Sức khỏe", "heart.fill", "#DC2626"),
            ("Giáo dục", "book.fill", "#0D9488"),
            ("Gia đình", "person.2.fill", "#16A34A"),
            ("Khác", "ellipsis.circle.fill", "#6B7280")
        ]

        var seededExpenseCats: [Category] = []
        for (idx, spec) in expenseSpecs.enumerated() {
            let cat = Category(
                id: SeedID.expenseCategories[idx],
                name: spec.0,
                type: .expense,
                iconName: spec.1,
                colorHex: spec.2,
                sortOrder: idx,
                isSystem: true
            )
            context.insert(cat)
            seededExpenseCats.append(cat)
        }

        // 3. Danh mục Thu nhập mặc định
        let incomeSpecs: [(String, String, String)] = [
            ("Lương", "briefcase.fill", "#16A34A"),
            ("Thưởng", "gift.fill", "#059669"),
            ("Freelance", "laptopcomputer", "#0284C7"),
            ("Đầu tư", "chart.line.uptrend.xyaxis", "#7C3AED"),
            ("Thu khác", "plus.circle.fill", "#6B7280")
        ]

        var seededIncomeCats: [Category] = []
        for (idx, spec) in incomeSpecs.enumerated() {
            let cat = Category(
                id: SeedID.incomeCategories[idx],
                name: spec.0,
                type: .income,
                iconName: spec.1,
                colorHex: spec.2,
                sortOrder: idx,
                isSystem: true
            )
            context.insert(cat)
            seededIncomeCats.append(cat)
        }

        // 4. Ngân sách mẫu mặc định
        let totalBudget = Budget(id: SeedID.totalBudget, category: nil, limitAmount: 8_000_000, period: .monthly)
        context.insert(totalBudget)
        if let foodCat = seededExpenseCats.first {
            context.insert(Budget(id: SeedID.foodBudget, category: foodCat, limitAmount: 3_500_000, period: .monthly))
        }

        // 5. Một vài giao dịch mẫu giúp người dùng nhìn thấy giao diện trực quan ngay lần mở đầu
        let now = Date.now
        let cal = Calendar.current
        if let foodCat = seededExpenseCats.first,
           let coffeeCat = seededExpenseCats.dropFirst().first,
           let moveCat = seededExpenseCats.dropFirst(2).first,
           let salaryCat = seededIncomeCats.first {
            context.insert(Transaction(type: .income, amount: 18_000_000, date: cal.date(byAdding: .day, value: -5, to: now) ?? now, note: "Lương tháng", wallet: bankWallet, category: salaryCat))
            context.insert(Transaction(type: .expense, amount: 35_000, date: now, note: "Cà phê sữa đá", wallet: momoWallet, category: coffeeCat))
            context.insert(Transaction(type: .expense, amount: 55_000, date: cal.date(byAdding: .hour, value: -3, to: now) ?? now, note: "Phở bò sáng", wallet: cashWallet, category: foodCat))
            context.insert(Transaction(type: .expense, amount: 70_000, date: cal.date(byAdding: .day, value: -1, to: now) ?? now, note: "Đổ xăng", wallet: cashWallet, category: moveCat))
        }

        try? context.save()

        // Đánh dấu đã seed lên iCloud Key-Value Store cho các thiết bị khác
        kvs.set(true, forKey: CloudSyncConfig.seedFlagKVSKey)
        kvs.synchronize()
    }
}
