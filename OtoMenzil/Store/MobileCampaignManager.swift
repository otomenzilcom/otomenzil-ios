import Foundation
import Observation
import UIKit

struct MobilePopupPayload: Decodable, Identifiable {
    let id: String
    let title: String?
    let body: String?
    let imageUrl: String?
    let buttonLabel: String?
    let buttonUrl: String?
    let dismissLabel: String?

    var imageURL: URL? {
        guard let imageUrl, !imageUrl.isEmpty else { return nil }
        return URL(string: imageUrl)
    }

    var actionURL: URL? {
        guard let buttonUrl, !buttonUrl.isEmpty else { return nil }
        return URL(string: buttonUrl)
    }
}

private struct PopupResponse: Decodable {
    let popup: MobilePopupPayload?
}

struct MobileNotificationItem: Decodable, Identifiable {
    let id: String
    let title: String?
    let body: String?
    let url: String?
}

@Observable
final class MobileCampaignManager {
    var activePopup: MobilePopupPayload?
    var unreadNotifications: [MobileNotificationItem] = []

    private let api = APIClient()
    private let deviceIdKey = "otomenzil.device.id"
    private let dismissedPopupPrefix = "otomenzil.popup.dismissed."

    var deviceId: String {
        if let existing = UserDefaults.standard.string(forKey: deviceIdKey), !existing.isEmpty {
            return existing
        }
        let id = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
        UserDefaults.standard.set(id, forKey: deviceIdKey)
        return id
    }

    @MainActor
    func bootstrap() async {
        await registerDevice(pushToken: PushNotificationService.latestToken ?? "")
        await refreshPopup()
        await refreshNotifications()
    }

    @MainActor
    func refreshPopup() async {
        guard let response: PopupResponse = try? await api.get("campaigns/popup") else { return }
        guard let popup = response.popup else {
            activePopup = nil
            return
        }
        let dismissKey = dismissedPopupPrefix + popup.id + "." + todayKey
        if UserDefaults.standard.bool(forKey: dismissKey) {
            activePopup = nil
            return
        }
        activePopup = popup
    }

    func dismissPopup(_ popup: MobilePopupPayload) {
        let dismissKey = dismissedPopupPrefix + popup.id + "." + todayKey
        UserDefaults.standard.set(true, forKey: dismissKey)
        activePopup = nil
    }

    @MainActor
    func refreshNotifications() async {
        struct NotificationsResponse: Decodable {
            let notifications: [MobileNotificationItem]
        }
        guard let response: NotificationsResponse = try? await api.get("campaigns/notifications") else { return }
        unreadNotifications = response.notifications
    }

    @MainActor
    private func registerDevice(pushToken: String) async {
        struct Body: Encodable {
            let deviceId: String
            let pushToken: String
        }
        struct OkResponse: Decodable { let ok: Bool }
        _ = try? await api.postEncodable("campaigns/device", body: Body(deviceId: deviceId, pushToken: pushToken)) as OkResponse
    }

    private var todayKey: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone.current
        return formatter.string(from: Date())
    }
}
