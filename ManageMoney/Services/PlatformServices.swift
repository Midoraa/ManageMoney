import Foundation
import LocalAuthentication
import UIKit
import UserNotifications
import Vision

// MARK: - Biometric Authentication Service (§3.10)

@MainActor
enum SecurityService {
    static func authenticate(reason: String = "Mở khóa ứng dụng ManageMoney") async -> Bool {
        let context = LAContext()
        var error: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            return true // Thiết bị không có Face ID / Passcode
        }

        return await withCheckedContinuation { continuation in
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, _ in
                continuation.resume(returning: success)
            }
        }
    }
}

// MARK: - On-device Receipt OCR Service using Apple Vision (§3.1)

enum ReceiptOCRService {
    struct ScanResult {
        let detectedAmount: Decimal?
        let rawText: String
    }

    static func scanReceipt(imageData: Data) async -> ScanResult {
        guard let image = UIImage(data: imageData), let cgImage = image.cgImage else {
            return ScanResult(detectedAmount: nil, rawText: "")
        }

        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, _ in
                let observations = (request.results as? [VNRecognizedTextObservation]) ?? []
                let lines = observations.compactMap { $0.topCandidates(1).first?.string }
                let fullText = lines.joined(separator: "\n")
                let amount = extractLikelyTotal(from: lines)
                continuation.resume(returning: ScanResult(detectedAmount: amount, rawText: fullText))
            }
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["vi-VN", "en-US"]

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: ScanResult(detectedAmount: nil, rawText: ""))
            }
        }
    }

    /// Trích xuất số tiền lớn nhất hợp lệ (thường là Tổng cộng trên hóa đơn VND)
    private static func extractLikelyTotal(from lines: [String]) -> Decimal? {
        let regex = try? NSRegularExpression(pattern: #"\b\d{1,3}(?:[.,]\d{3})+\b"#)
        var candidates: [Decimal] = []

        for line in lines {
            let range = NSRange(line.startIndex..., in: line)
            let matches = regex?.matches(in: line, range: range) ?? []
            for match in matches {
                if let swiftRange = Range(match.range, in: line) {
                    let digitsOnly = line[swiftRange].replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: "")
                    if let value = Decimal(string: digitsOnly), value >= 1_000, value <= 500_000_000 {
                        candidates.append(value)
                    }
                }
            }
        }
        return candidates.max()
    }
}

// MARK: - Receipt Image Compression for CloudKit CKAsset

enum ImageCompressionService {
    /// Thu nhỏ tối đa 1600px và nén JPEG 0.7 giúp đồng bộ CKAsset nhanh & tiết kiệm dung lượng iCloud
    static func compressReceipt(_ data: Data, maxDimension: CGFloat = 1600, quality: CGFloat = 0.7) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let size = image.size
        let longestSide = max(size.width, size.height)

        let targetImage: UIImage
        if longestSide > maxDimension && longestSide > 0 {
            let scale = maxDimension / longestSide
            let newSize = CGSize(width: size.width * scale, height: size.height * scale)
            let format = UIGraphicsImageRendererFormat.default()
            format.scale = 1
            let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
            targetImage = renderer.image { _ in
                image.draw(in: CGRect(origin: .zero, size: newSize))
            }
        } else {
            targetImage = image
        }
        return targetImage.jpegData(compressionQuality: quality)
    }
}

// MARK: - Export CSV / JSON Service (§3.7 & §3.10)

enum ExportService {
    static func exportCSV(transactions: [Transaction]) -> URL? {
        let dateFormatter = ISO8601DateFormatter()
        var rows: [String] = ["Ngay,Loai,SoTien,TienTe,DanhMuc,Vi,ViNhan,GhiChu,The"]

        for tx in transactions.filter({ !$0.isSoftDeleted }).sorted(by: { $0.date > $1.date }) {
            let dateStr = dateFormatter.string(from: tx.date)
            let typeStr = tx.type.displayName
            let amountStr = NSDecimalNumber(decimal: tx.amount).stringValue
            let currency = tx.wallet?.currencyCode ?? "VND"
            let catName = escapeCSV(tx.category?.name ?? "")
            let walletName = escapeCSV(tx.wallet?.name ?? "")
            let toWalletName = escapeCSV(tx.toWallet?.name ?? "")
            let note = escapeCSV(tx.note ?? "")
            let tags = escapeCSV((tx.tags ?? []).map(\.name).joined(separator: "; "))

            rows.append("\(dateStr),\(typeStr),\(amountStr),\(currency),\(catName),\(walletName),\(toWalletName),\(note),\(tags)")
        }

        let csvString = "\u{FEFF}" + rows.joined(separator: "\n") // UTF-8 BOM để mở Excel tiếng Việt không lỗi font
        let fileURL = FileManager.default.temporaryDirectory.appendingPathComponent("ManageMoney_Export.csv")
        do {
            try csvString.write(to: fileURL, atomically: true, encoding: .utf8)
            return fileURL
        } catch {
            return nil
        }
    }

    private static func escapeCSV(_ value: String) -> String {
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }
}

// MARK: - Local Notifications for Budget Alerts (§3.4)

enum NotificationService {
    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    static func scheduleBudgetAlert(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}
