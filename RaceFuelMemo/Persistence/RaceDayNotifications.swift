import Foundation
import UserNotifications

@MainActor
final class RaceDayNotifications {
    static let shared = RaceDayNotifications()
    private let center = UNUserNotificationCenter.current()
    private let prefix = "race-day."
    private var revision = 0

    nonisolated static func scheduledEvents(for session: RaceDaySession, now: Date) -> [(RaceDaySession.Event, Date)] {
        guard session.status != .finished else { return [] }
        let elapsed = session.elapsed(at: now)
        return session.events.compactMap { event -> (RaceDaySession.Event, Date)? in
            guard event.kind == .fueling || event.kind == .cutoff else { return nil }
            if let date = event.fixedDate { return date > now ? (event, date) : nil }
            guard session.status == .running else { return nil }
            let date = now.addingTimeInterval(Double(event.elapsedSeconds) - elapsed)
            return date > now ? (event, date) : nil
        }.sorted { $0.1 < $1.1 }
    }

    func update(_ session: RaceDaySession, enabled: Bool) async throws {
        revision += 1
        let current = revision
        let batch = UUID().uuidString
        let pending = await center.pendingNotificationRequests()
        guard current == revision else { return }
        let own = pending.filter { $0.identifier.hasPrefix(prefix) }.map(\.identifier)
        center.removePendingNotificationRequests(withIdentifiers: own)
        guard enabled, session.status != .finished else { return }
        let settings = await center.notificationSettings()
        let allowed: Bool
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral: allowed = true
        case .notDetermined: allowed = try await center.requestAuthorization(options: [.alert, .sound])
        default: allowed = false
        }
        guard current == revision else { return }
        guard allowed else { throw RaceDayNotificationError.denied }
        let events = Self.scheduledEvents(for: session, now: Date())
        // iOS limits all pending local notifications; never displace other features.
        let slots = max(0, 64 - (pending.count - own.count))
        guard events.count <= slots else { throw RaceDayNotificationError.tooMany }
        var added: [String] = []
        do {
            for (event, date) in events {
                guard current == revision else { throw CancellationError() }
                let content = UNMutableNotificationContent()
                content.title = event.kind == .cutoff ? String(localized: "関門の予定時刻") : String(localized: "補給の予定時刻")
                content.body = event.title
                content.sound = .default
                let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
                let id = "\(prefix)\(session.id.uuidString).\(batch).\(event.id)"
                try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)))
                added.append(id)
            }
        } catch {
            center.removePendingNotificationRequests(withIdentifiers: added)
            throw error
        }
    }
}

enum RaceDayNotificationError: LocalizedError {
    case denied, tooMany
    var errorDescription: String? {
        switch self {
        case .denied: String(localized: "通知が許可されていません。アプリ内で予定を確認できます。")
        case .tooMany: String(localized: "通知の登録数が上限を超えるため、Race Day通知を登録できません。")
        }
    }
}
