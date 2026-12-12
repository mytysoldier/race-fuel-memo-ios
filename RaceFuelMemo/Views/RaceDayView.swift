import SwiftUI
import UserNotifications

@MainActor
@Observable
final class RaceDayStore {
    private let defaults: UserDefaults
    private let key = "raceDay.activeSession.v1"
    private let notifications = RaceDayNotifications.shared
    private let activitySync: @MainActor (RaceDaySession, Bool) async -> String?
    private var syncTask: Task<Void, Never>?
    private(set) var notificationError: String?
    private(set) var activityMessage: String?
    private(set) var session: RaceDaySession?
    private(set) var storageError: Bool = false

    init(defaults: UserDefaults? = nil,
         activitySync: @escaping @MainActor (RaceDaySession, Bool) async -> String? = { session, allowStart in
             await RaceDayLiveActivity.sync(session, allowStart: allowStart)
         }) {
        #if DEBUG
        let defaults = defaults ?? (ProcessInfo.processInfo.arguments.contains("--ui-testing")
            ? UserDefaults(suiteName: "com.mytysoldier.RaceFuelMemo.UITests")! : .standard)
        #else
        let defaults = defaults ?? .standard
        #endif
        self.defaults = defaults
        self.activitySync = activitySync
        if let data = defaults.data(forKey: key) {
            do { session = try JSONDecoder().decode(RaceDaySession.self, from: data) }
            catch { storageError = true }
        }
    }

    func save(_ updated: RaceDaySession) -> Bool {
        guard !storageError, let data = try? JSONEncoder().encode(updated) else { return false }
        defaults.set(data, forKey: key)
        let isNew = session?.id != updated.id
        session = updated
        let previousTask = syncTask
        syncTask = Task {
            await previousTask?.value
            guard isCurrent(updated) else { return }
            activityMessage = await activitySync(updated, isNew)
            guard isCurrent(updated) else { return }
            do {
                try await notifications.update(updated, enabled: updated.notificationsEnabled)
                notificationError = nil
            } catch is CancellationError {
            } catch { notificationError = error.localizedDescription }
        }
        return true
    }

    private func isCurrent(_ expected: RaceDaySession) -> Bool {
        guard let data = defaults.data(forKey: key),
              let current = try? JSONDecoder().decode(RaceDaySession.self, from: data) else { return false }
        return current == expected
    }

    func refreshActivity() async {
        guard let session, session.status != .finished else { return }
        let previousTask = syncTask
        let task = Task {
            await previousTask?.value
            guard isCurrent(session) else { return }
            let message = await activitySync(session, false)
            guard isCurrent(session) else { return }
            activityMessage = message
        }
        syncTask = task
        await task.value
    }
}

struct RaceDayView: View {
    let plan: RacePlan
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(ProStore.self) private var proStore
    @State private var store = RaceDayStore()
    @State private var selectedPlan: UUID?
    @State private var showsFinish = false
    @State private var showsPause = false
    @State private var showsStart = false
    @State private var wantsNotifications = false

    var body: some View {
        NavigationStack {
            Group {
                if store.storageError {
                    ContentUnavailableView("Race Dayを読み込めません", systemImage: "exclamationmark.triangle")
                } else if let session = store.session, session.status != .finished {
                    if session.raceID == plan.id { active(session) }
                    else { ContentUnavailableView("別のレースが進行中です", systemImage: "figure.run", description: Text(session.raceName)) }
                } else if proStore.canUse(.raceDay) { setup }
                else { ProPaywallView(feature: .raceDay) }
            }
            .task {
                if let session = store.session, session.raceID == plan.id, session.status != .finished {
                    await store.refreshActivity()
                }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active, store.session?.raceID == plan.id {
                    Task { await store.refreshActivity() }
                }
            }
            .navigationTitle("Race Day")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("閉じる") { dismiss() } } }
        }
    }

    private var setup: some View {
        Form {
            Section("プラン") {
                Picker("Race Dayで使うプラン", selection: $selectedPlan) {
                    Text("基本の目標タイム").tag(UUID?.none)
                    ForEach(plan.pacePlans) { pace in
                        Text(pace.name).tag(Optional(pace.id))
                    }
                }
                Toggle("補給と関門の予定時刻に通知", isOn: $wantsNotifications)
                Text("Live Activityは最大8時間です。古い表示はアプリを開いて更新してください。")
                    .font(.footnote).foregroundStyle(.secondary)
                Text("通過・補給は開始操作を基準に表示します。関門は設定した時計時刻です。実際の位置は追跡しません。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if let error = planError { Section { Text(error).foregroundStyle(.red) } }
            Section { Button("レースを開始") { showsStart = true }.disabled(planError != nil).confirmationDialog("レースを開始しますか？", isPresented: $showsStart, titleVisibility: .visible) {
                Button("開始") {
                    var session = RaceDaySession(plan: plan, pacePlanID: selectedPlan, now: Date())
                    session.notificationsEnabled = wantsNotifications
                    _ = store.save(session)
                }
                Button("キャンセル", role: .cancel) {}
            } }
        }
        .onAppear { selectedPlan = plan.selectedPacePlanID }
    }

    private var planError: String? {
        let selected = RaceDaySession.planForSession(plan, pacePlanID: selectedPlan)
        if let error = RaceCheckpointValidator.error(for: selected) { return error }
        return RaceFuelingPlanCalculator.validationError(for: selected)
    }

    private func active(_ session: RaceDaySession) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            List {
                Section {
                    Text(session.status == .paused ? String(localized: "一時停止中") : String(localized: "進行中")).font(.headline)
                    Text(RacePlanCalculator.formatDuration(Int(session.elapsed(at: context.date)))).font(.largeTitle.monospacedDigit())
                    Text("時刻は計画に基づく目安です。実際の進行とは異なります。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if let message = store.activityMessage { Section { Text(message).font(.footnote) } }
                if let error = store.notificationError { Section { Text(error).foregroundStyle(.red) } }
                Section("次の予定") {
                    eventRow("通過地点", event: session.next(.checkpoint, at: context.date))
                    eventRow("補給", event: session.next(.fueling, at: context.date))
                    eventRow("関門", event: session.next(.cutoff, at: context.date))
                }
                Section {
                    Toggle("補給と関門の予定時刻に通知", isOn: Binding(
                        get: { session.notificationsEnabled },
                        set: { enabled in
                            var updated = session
                            updated.notificationsEnabled = enabled
                            _ = store.save(updated)
                        }
                    ))
                    if session.status == .running {
                        Button("一時停止") { showsPause = true }
                            .confirmationDialog("一時停止しますか？", isPresented: $showsPause, titleVisibility: .visible) {
                                Button("一時停止") { var updated = session; updated.pause(at: Date()); _ = store.save(updated) }
                                Button("キャンセル", role: .cancel) {}
                            }
                    } else {
                        Button("再開") { var updated = session; updated.resume(at: Date()); _ = store.save(updated) }
                    }
                    Button("レースを終了", role: .destructive) { showsFinish = true }
                        .confirmationDialog("レースを終了しますか？", isPresented: $showsFinish, titleVisibility: .visible) {
                            Button("終了", role: .destructive) { var updated = session; updated.finish(at: Date()); _ = store.save(updated) }
                            Button("キャンセル", role: .cancel) {}
                        }
                }
            }
        }
    }

    private func eventRow(_ title: LocalizedStringKey, event: RaceDaySession.Event?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            if let event {
                Text(event.title).font(.headline)
                if let fixedDate = event.fixedDate { Text(fixedDate, style: .time) }
                else { Text(RacePlanCalculator.formatDuration(event.elapsedSeconds)) }
            } else { Text("予定なし").foregroundStyle(.secondary) }
        }
    }
}
