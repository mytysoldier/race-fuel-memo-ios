import ActivityKit
import Foundation

@MainActor
enum RaceDayLiveActivity {
    static func sync(_ session: RaceDaySession, now: Date = Date(), allowStart: Bool = false) async -> String? {
        let activities = Activity<RaceDayActivityAttributes>.activities
        if session.status == .finished {
            for activity in activities where activity.attributes.sessionID == session.id {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            return nil
        }
        let checkpoint = session.next(.checkpoint, at: now)
        let fuel = session.next(.fueling, at: now)
        let cutoff = session.next(.cutoff, at: now)
        let elapsed = session.elapsed(at: now)
        let dates = [checkpoint, fuel, cutoff].compactMap { event -> Date? in
            guard let event else { return nil }
            if let date = event.fixedDate { return date }
            guard session.status == .running else { return nil }
            return now.addingTimeInterval(max(0, Double(event.elapsedSeconds) - elapsed))
        }
        func label(_ prefix: String, _ event: RaceDaySession.Event?) -> String {
            guard let event else { return "\(prefix): —" }
            let time = event.fixedDate.map { $0.formatted(date: .omitted, time: .shortened) }
                ?? RacePlanCalculator.formatDuration(event.elapsedSeconds)
            return "\(prefix): \(event.title) · \(time)"
        }
        let state = RaceDayActivityAttributes.ContentState(
            checkpoint: label(String(localized: "通過地点"), checkpoint),
            fuel: label(String(localized: "補給"), fuel),
            cutoff: label(String(localized: "関門"), cutoff),
            nextChange: dates.min(), paused: session.status == .paused)
        let content = ActivityContent(state: state, staleDate: dates.min())
        if let existing = activities.first(where: { $0.attributes.sessionID == session.id }) {
            await existing.update(content)
            return nil
        }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            return String(localized: "Live Activityを利用できません。アプリ内で予定を確認できます。")
        }
        guard allowStart else {
            return String(localized: "Live Activityは終了しています。アプリ内で予定を確認できます。")
        }
        do {
            _ = try Activity<RaceDayActivityAttributes>.request(attributes: .init(raceName: session.raceName, sessionID: session.id), content: content, pushType: nil)
            return nil
        } catch {
            return String(localized: "Live Activityを開始できませんでした。アプリ内で予定を確認できます。")
        }
    }
}
