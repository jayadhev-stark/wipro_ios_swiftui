import Foundation
import UserNotifications

final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()
    private override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .badge])
    }

    private func identifierPrefix(for medication: Medication) -> String {
        medication.id.uuidString + "-"
    }

    func schedule(for medication: Medication) {
        guard medication.isActive else { return }
        let center = UNUserNotificationCenter.current()
        // Replace requests for this medication before adding the updated set.
        let prefix = identifierPrefix(for: medication)
        let requests = medication.times.enumerated().map { index, time -> UNNotificationRequest in
            let content = UNMutableNotificationContent()
            content.title = "Medication reminder"
            content.body = "It's time to take \(medication.name) – \(medication.dosage)."
            content.sound = .default
            content.categoryIdentifier = "MEDICATION_REMINDER"
            let components = Calendar.current.dateComponents([.hour, .minute], from: time)
            var triggerComponents = DateComponents()
            triggerComponents.hour = components.hour
            triggerComponents.minute = components.minute
            let trigger = UNCalendarNotificationTrigger(dateMatching: triggerComponents, repeats: true)
            let request = UNNotificationRequest(
                identifier: "\(medication.id.uuidString)-\(index)",
                content: content,
                trigger: trigger
            )
            return request
        }
        center.getPendingNotificationRequests { existing in
            let oldIDs = existing.map(\.identifier).filter { $0.hasPrefix(prefix) }
            center.removePendingNotificationRequests(withIdentifiers: oldIDs)
            requests.forEach { center.add($0) }
        }
    }

    func cancel(for medication: Medication) {
        let prefix = identifierPrefix(for: medication)
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { requests in
            let ids = requests.map(\.identifier).filter { $0.hasPrefix(prefix) }
            center.removePendingNotificationRequests(withIdentifiers: ids)
        }
        center.getDeliveredNotifications { notifications in
            let ids = notifications.map(\.request.identifier).filter { $0.hasPrefix(prefix) }
            center.removeDeliveredNotifications(withIdentifiers: ids)
        }
    }
}
