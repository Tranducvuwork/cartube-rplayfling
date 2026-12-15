import Foundation
import CryptoKit
import UIKit

// MARK: - Models

struct LicenseInfo: Codable {
    var activated: Bool
    var expiresAt: Date?
    var days: Int
    var plan: String
    var key: String
}

// MARK: - CarTubeLicense

@MainActor
final class CarTubeLicense: ObservableObject {
    static let shared = CarTubeLicense()

    @Published private(set) var info: LicenseInfo?
    @Published private(set) var isChecking = false

    private let baseURL = "https://cartube.io.vn"
    private let storageKey = "ct_lic"
    private var watchdogTask: Task<Void, Never>?

    // Mirrors Android CtLicense.isActivated: no expiry, not yet expired, or perpetual plan.
    var isActivated: Bool {
        guard let info, info.activated else { return false }
        guard let exp = info.expiresAt else { return true }
        return Date() <= exp || isPerpetual(info)
    }

    private init() {
        load()
        if isActivated { startWatchdog() }
    }

    // MARK: - Device ID

    var deviceID: String {
        let raw = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
        let hash = SHA256.hash(data: Data(raw.utf8))
        let hex = hash.compactMap { String(format: "%02x", $0) }.joined()
        return "HW-" + String(hex.prefix(24)).uppercased()
    }

    /// Key shown in Settings, e.g. CT-****-****-PV6H (same masking as Android).
    var maskedKey: String {
        let k = (info?.key ?? "").trimmingCharacters(in: .whitespaces).uppercased()
        guard !k.isEmpty else { return "" }
        let parts = k.split(separator: "-")
        if parts.count >= 4 { return "\(parts[0])-****-****-\(parts[parts.count - 1])" }
        return k.count <= 8 ? "****" : "\(k.prefix(3))****\(k.suffix(4))"
    }

    // MARK: - API

    func activate(key rawKey: String) async throws {
        isChecking = true
        defer { isChecking = false }

        let key = rawKey.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard let json = await post("/v1/activate", key: key) else {
            throw LicenseError.serverError
        }
        guard json["ok"] as? Bool == true else {
            throw LicenseError.server(json["error"] as? String ?? "?")
        }
        save(json: json, key: key, fallbackPlan: "")
        startWatchdog()
    }

    func check() async {
        guard let info, info.activated, !info.key.isEmpty else { return }
        // Network failure keeps the cached state; an explicit rejection revokes it.
        guard let json = await post("/v1/check", key: info.key) else { return }
        if json["ok"] as? Bool == true {
            save(json: json, key: info.key, fallbackPlan: info.plan)
        } else {
            self.info = nil
            UserDefaults.standard.removeObject(forKey: storageKey)
            watchdogTask?.cancel()
        }
    }

    func deactivate() async {
        guard let info else { return }
        var req = URLRequest(url: URL(string: "\(baseURL)/v1/deactivate")!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: [
            "key": info.key,
            "device": deviceID
        ])
        _ = try? await URLSession.shared.data(for: req)
        self.info = LicenseInfo(activated: false, expiresAt: nil, days: 0, plan: "", key: "")
        save()
        watchdogTask?.cancel()
    }

    // MARK: - Private

    /// Returns the JSON body for any HTTP status (the server reports errors in the body), or nil on network failure.
    private func post(_ path: String, key: String) async -> [String: Any]? {
        var req = URLRequest(url: URL(string: baseURL + path)!)
        req.httpMethod = "POST"
        req.timeoutInterval = 8
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: ["key": key, "device": deviceID])
        guard let (data, _) = try? await URLSession.shared.data(for: req) else { return nil }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }

    private func save(json: [String: Any], key: String, fallbackPlan: String) {
        // expires_at is epoch seconds; 0 or absent means no expiry.
        let ts = (json["expires_at"] as? NSNumber)?.doubleValue ?? 0
        info = LicenseInfo(
            activated: true,
            expiresAt: ts > 0 ? Date(timeIntervalSince1970: ts) : nil,
            days: (json["days"] as? NSNumber)?.intValue ?? -1,
            plan: json["plan"] as? String ?? fallbackPlan,
            key: key
        )
        save()
    }

    func isPerpetual(_ info: LicenseInfo) -> Bool {
        if info.days == 0 { return true }
        let p = info.plan.trimmingCharacters(in: .whitespaces).lowercased()
        return ["vinhvien", "vinh vien", "life", "permanent", "ctv"].contains(p)
    }

    private func startWatchdog() {
        watchdogTask?.cancel()
        watchdogTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 15_000_000_000)
                await check()
            }
        }
    }

    private func save() {
        if let encoded = try? JSONEncoder().encode(info) {
            UserDefaults.standard.set(encoded, forKey: storageKey)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode(LicenseInfo.self, from: data) else { return }
        info = decoded
    }
}

enum LicenseError: LocalizedError {
    case serverError
    case server(String)
    var errorDescription: String? {
        switch self {
        case .serverError: return "Không kết nối được máy chủ"
        case .server("key_not_found"): return "Key không tồn tại"
        case .server("disabled"): return "Key đã bị khoá"
        case .server("bound_other"): return "Key đang dùng ở máy khác"
        case .server("expired"): return "Key đã hết hạn"
        case .server("missing_params"): return "Thiếu thông tin"
        case .server(let code): return "Lỗi: \(code)"
        }
    }
}
