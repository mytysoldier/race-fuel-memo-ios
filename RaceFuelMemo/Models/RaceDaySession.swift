import Foundation

/// A frozen plan keeps a running race consistent when its source plan is edited.
struct RaceDaySession: Codable, Equatable {
    enum Status: String, Codable { case running, paused, finished }
    struct Event: Codable, Equatable, Identifiable {
        enum Kind: String, Codable { case checkpoint, fueling, cutoff }
        let id: String
        let kind: Kind
        let title: String
        let elapsedSeconds: Int
        var fixedDate: Date? = nil
    }
    let id: UUID
    let raceID: UUID
    let raceName: String
    let pacePlanID: UUID?
    let events: [Event]
    var status: Status
    var notificationsEnabled = false
    var startedAt: Date
    var accumulatedSeconds: TimeInterval
    var resumedAt: Date?

    static func planForSession(_ plan: RacePlan, pacePlanID: UUID?) -> RacePlan {
        var selected = plan
        selected.selectedPacePlanID = pacePlanID
        // The base target is a valid Race Day choice even when saved plans exist.
        // Work on a copy so the original A/B/C plans remain untouched.
        if pacePlanID == nil { selected.pacePlans = [] }
        return selected
    }

    init(plan: RacePlan, pacePlanID: UUID?, now: Date) {
        var chosenPlan = Self.planForSession(plan, pacePlanID: pacePlanID)
        if chosenPlan.fuelingEvents.isEmpty {
            chosenPlan.fuelingEvents = RaceFuelingPlanCalculator.initialEvents(for: chosenPlan)
        }
        self.id = UUID()
        self.raceID = plan.id
        self.raceName = plan.name
        self.pacePlanID = pacePlanID
        var checkpoints = RacePlanCalculator.checkpointSchedules(for: chosenPlan).map {
            Event(id: "checkpoint.\($0.id.uuidString)", kind: .checkpoint,
                  title: "\($0.checkpoint.name) · \(RacePlanCalculator.formatDistance($0.checkpoint.distanceKm))", elapsedSeconds: $0.elapsedSeconds)
        }
        if chosenPlan.checkpoints.isEmpty {
            checkpoints = RacePlanCalculator.calculate(for: chosenPlan).splitTimes.map {
                Event(id: "split.\($0.distanceKm)", kind: .checkpoint,
                      title: $0.distanceText, elapsedSeconds: $0.elapsedSeconds)
            }
        }
        let fuel = RaceFuelingPlanCalculator.schedule(for: chosenPlan).map {
            Event(id: "fuel.\($0.id.uuidString)", kind: .fueling,
                  title: "\($0.event.name) · \(RacePlanCalculator.formatDistance($0.distanceKm))", elapsedSeconds: $0.elapsedSeconds)
        }
        let cutoffs = chosenPlan.checkpoints.compactMap { checkpoint -> Event? in
            guard let cutoff = checkpoint.cutoffTime else { return nil }
            let seconds = Int(cutoff.timeIntervalSince(chosenPlan.startTime).rounded())
            guard seconds >= 0 else { return nil }
            return Event(id: "cutoff.\(checkpoint.id.uuidString)", kind: .cutoff,
                         title: checkpoint.name, elapsedSeconds: seconds, fixedDate: cutoff)
        }
        self.events = (checkpoints + fuel + cutoffs).sorted {
            $0.elapsedSeconds == $1.elapsedSeconds ? $0.id < $1.id : $0.elapsedSeconds < $1.elapsedSeconds
        }
        self.status = .running
        self.startedAt = now
        self.accumulatedSeconds = 0
        self.resumedAt = now
    }

    func elapsed(at now: Date) -> TimeInterval {
        accumulatedSeconds + (status == .running ? max(0, now.timeIntervalSince(resumedAt ?? now)) : 0)
    }

    func next(_ kind: Event.Kind, at now: Date) -> Event? {
        let elapsed = elapsed(at: now)
        return events.first { event in
            guard event.kind == kind else { return false }
            if let fixedDate = event.fixedDate { return fixedDate >= now }
            return Double(event.elapsedSeconds) >= elapsed
        }
    }

    mutating func pause(at now: Date) {
        guard status == .running else { return }
        accumulatedSeconds = elapsed(at: now)
        resumedAt = nil
        status = .paused
    }

    mutating func resume(at now: Date) {
        guard status == .paused else { return }
        resumedAt = now
        status = .running
    }

    mutating func finish(at now: Date) {
        guard status != .finished else { return }
        accumulatedSeconds = elapsed(at: now)
        resumedAt = nil
        status = .finished
    }
}
