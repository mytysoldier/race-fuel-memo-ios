import Foundation

struct RacePlan: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var raceDate: Date
    var startTime: Date
    var distanceKm: Double
    var targetHours: Int
    var targetMinutes: Int
    var gelCount: Int
    var gelNames: [String]?
    var memo: String
    /// Private race-day preparation. Never included in shared card output.
    var privatePreparationMemo: String
    var checklistItems: [ChecklistItem]
    var checklistNotificationsEnabled: Bool
    var checkpoints: [RaceCheckpoint]
    var pacePlans: [RacePacePlan]
    var selectedPacePlanID: UUID?
    var fuelingEvents: [RaceFuelingEvent]
    var preRaceActivities: [PreRaceActivity]
    var fuelingReview: [FuelingReviewEntry]
    var courseElevation: CourseElevationProfile?
    var courseAdjustments: [CourseAdjustmentRecord]

    init(
        id: UUID = UUID(),
        name: String,
        raceDate: Date,
        startTime: Date,
        distanceKm: Double,
        targetHours: Int,
        targetMinutes: Int,
        gelCount: Int,
        gelNames: [String] = [],
        memo: String = "",
        privatePreparationMemo: String = "",
        checklistItems: [ChecklistItem] = RacePlan.defaultChecklistItems,
        checklistNotificationsEnabled: Bool = false,
        checkpoints: [RaceCheckpoint] = [],
        pacePlans: [RacePacePlan] = [],
        selectedPacePlanID: UUID? = nil,
        fuelingEvents: [RaceFuelingEvent] = [],
        preRaceActivities: [PreRaceActivity] = []
    ) {
        self.id = id
        self.name = name
        self.raceDate = raceDate
        self.startTime = startTime
        self.distanceKm = distanceKm
        self.targetHours = targetHours
        self.targetMinutes = targetMinutes
        self.gelCount = gelCount
        self.gelNames = gelNames
        self.memo = memo
        self.privatePreparationMemo = privatePreparationMemo
        self.checklistItems = checklistItems
        self.checklistNotificationsEnabled = checklistNotificationsEnabled
        self.checkpoints = checkpoints
        self.pacePlans = pacePlans
        self.selectedPacePlanID = selectedPacePlanID
        self.fuelingEvents = fuelingEvents
        self.preRaceActivities = preRaceActivities
        self.fuelingReview = []
        self.courseElevation = nil
        self.courseAdjustments = []
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, raceDate, startTime, distanceKm, targetHours, targetMinutes
        case gelCount, gelNames, memo, privatePreparationMemo, checklistItems, checklistNotificationsEnabled, checkpoints, pacePlans
        case selectedPacePlanID, fuelingEvents, courseElevation, courseAdjustments, preRaceActivities, fuelingReview
    }

    private enum LegacyCodingKeys: String, CodingKey { case courseAdjustment }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(UUID.self, forKey: .id)
        name = try values.decode(String.self, forKey: .name)
        raceDate = try values.decode(Date.self, forKey: .raceDate)
        startTime = try values.decode(Date.self, forKey: .startTime)
        distanceKm = try values.decode(Double.self, forKey: .distanceKm)
        targetHours = try values.decode(Int.self, forKey: .targetHours)
        targetMinutes = try values.decode(Int.self, forKey: .targetMinutes)
        gelCount = try values.decodeIfPresent(Int.self, forKey: .gelCount) ?? 0
        gelNames = try values.decodeIfPresent([String].self, forKey: .gelNames)
        memo = try values.decodeIfPresent(String.self, forKey: .memo) ?? ""
        privatePreparationMemo = try values.decodeIfPresent(String.self, forKey: .privatePreparationMemo) ?? ""
        checklistItems = try values.decodeIfPresent([ChecklistItem].self, forKey: .checklistItems) ?? []
        checklistNotificationsEnabled = try values.decodeIfPresent(Bool.self, forKey: .checklistNotificationsEnabled) ?? false
        pacePlans = try values.decodeIfPresent([RacePacePlan].self, forKey: .pacePlans) ?? []
        selectedPacePlanID = try values.decodeIfPresent(UUID.self, forKey: .selectedPacePlanID)
        fuelingEvents = try values.decodeIfPresent([RaceFuelingEvent].self, forKey: .fuelingEvents) ?? []
        preRaceActivities = try values.decodeIfPresent([PreRaceActivity].self, forKey: .preRaceActivities) ?? []
        fuelingReview = try values.decodeIfPresent([FuelingReviewEntry].self, forKey: .fuelingReview) ?? []
        courseElevation = try values.decodeIfPresent(CourseElevationProfile.self, forKey: .courseElevation)
        if let records = try values.decodeIfPresent([CourseAdjustmentRecord].self, forKey: .courseAdjustments) {
            courseAdjustments = records
        } else {
            let legacy = try decoder.container(keyedBy: LegacyCodingKeys.self)
            courseAdjustments = try legacy.decodeIfPresent(CourseAdjustmentRecord.self, forKey: .courseAdjustment).map { [$0] } ?? []
        }

        checkpoints = try values.decodeIfPresent([RaceCheckpoint].self, forKey: .checkpoints) ?? []
        // Checkpoint kind was introduced after v2 storage. A legacy checkpoint at
        // the race distance represented the finish, so normalize it on load.
        for index in checkpoints.indices where !checkpoints[index].wasKindExplicitlyStored
            && abs(checkpoints[index].distanceKm - distanceKm) < 0.000_001 {
            checkpoints[index].kind = .finish
            checkpoints[index] = normalizedFinishCheckpoint(checkpoints[index])
        }
        normalizePacePlans()
        normalizeFuelingEvents()
    }
}

/// Absolute dates belong to this race and are excluded from reusable templates.
struct PreRaceActivity: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var date: Date
    var location: String
    var note: String

    init(id: UUID = UUID(), name: String = "", date: Date, location: String = "", note: String = "") {
        self.id = id
        self.name = name
        self.date = date
        self.location = location
        self.note = note
    }
}

/// The offsets are editable examples, not race-specific recommendations.
struct PreRaceActivitySuggestion: Identifiable, Equatable {
    let id: String
    let name: String
    var minutesBeforeStart: Int
    var isSelected = false

    static var examples: [PreRaceActivitySuggestion] {
        [
            .init(id: "arrival", name: String(localized: "会場到着"), minutesBeforeStart: 120),
            .init(id: "registration", name: String(localized: "受付"), minutesBeforeStart: 90),
            .init(id: "baggage", name: String(localized: "荷物預け"), minutesBeforeStart: 60),
            .init(id: "assembly", name: String(localized: "整列"), minutesBeforeStart: 30)
        ]
    }

    func date(relativeTo start: Date) -> Date {
        start.addingTimeInterval(-TimeInterval(minutesBeforeStart) * 60)
    }

    static func createSelected(_ suggestions: [Self], start: Date) -> [PreRaceActivity] {
        suggestions.filter(\.isSelected).map {
            PreRaceActivity(name: $0.name, date: $0.date(relativeTo: start))
        }.chronologicallySorted
    }
}

extension Array where Element == PreRaceActivity {
    var chronologicallySorted: [PreRaceActivity] {
        sorted { $0.date == $1.date ? $0.id.uuidString < $1.id.uuidString : $0.date < $1.date }
    }
}

enum RaceCheckpointKind: String, CaseIterable, Codable {
    case regular
    case aidStation
    case cutoff
    case turnaround
    case finish

    var title: String {
        switch self {
        case .regular: String(localized: "通常地点")
        case .aidStation: String(localized: "給水所")
        case .cutoff: String(localized: "関門")
        case .turnaround: String(localized: "折り返し")
        case .finish: String(localized: "ゴール")
        }
    }
}

/// A point on the course. The legacy aid-station flag is retained for existing v2 documents.
struct RaceCheckpoint: Identifiable, Codable, Equatable {
    let id: UUID
    var order: Int
    var name: String
    var distanceKm: Double
    var plannedElapsedSeconds: Int?
    var cutoffTime: Date?
    var hasAidStation: Bool
    var kind: RaceCheckpointKind
    var segmentNote: String
    var cautionNote: String
    fileprivate var wasKindExplicitlyStored: Bool

    init(id: UUID = UUID(), order: Int, name: String, distanceKm: Double,
         plannedElapsedSeconds: Int? = nil, cutoffTime: Date? = nil, hasAidStation: Bool = false,
         kind: RaceCheckpointKind = .regular, segmentNote: String = "", cautionNote: String = "") {
        self.id = id
        self.order = order
        self.name = name
        self.distanceKm = distanceKm
        self.plannedElapsedSeconds = plannedElapsedSeconds
        self.cutoffTime = cutoffTime
        self.hasAidStation = hasAidStation || kind == .aidStation
        self.kind = kind
        self.segmentNote = segmentNote
        self.cautionNote = cautionNote
        self.wasKindExplicitlyStored = true
    }

    private enum CodingKeys: String, CodingKey {
        case id, order, name, distanceKm, plannedElapsedSeconds, cutoffTime
        case hasAidStation, kind, segmentNote, cautionNote
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(UUID.self, forKey: .id)
        order = try values.decode(Int.self, forKey: .order)
        name = try values.decode(String.self, forKey: .name)
        distanceKm = try values.decode(Double.self, forKey: .distanceKm)
        plannedElapsedSeconds = try values.decodeIfPresent(Int.self, forKey: .plannedElapsedSeconds)
        cutoffTime = try values.decodeIfPresent(Date.self, forKey: .cutoffTime)
        hasAidStation = try values.decodeIfPresent(Bool.self, forKey: .hasAidStation) ?? false
        wasKindExplicitlyStored = values.contains(.kind)
        kind = try values.decodeIfPresent(RaceCheckpointKind.self, forKey: .kind)
            ?? (cutoffTime != nil ? .cutoff : hasAidStation ? .aidStation : .regular)
        if kind == .aidStation { hasAidStation = true }
        segmentNote = try values.decodeIfPresent(String.self, forKey: .segmentNote) ?? ""
        cautionNote = try values.decodeIfPresent(String.self, forKey: .cautionNote) ?? ""
    }
}

struct RacePacePlan: Identifiable, Codable, Equatable {
    let id: UUID
    var order: Int
    var name: String
    var targetSeconds: Int
    var segments: [RacePaceSegment]
    var strategy: RacePaceStrategy
    var halfDifferenceSeconds: Int
    var kickDistanceKm: Double
    var kickGainSecondsPerKm: Int

    init(id: UUID = UUID(), order: Int, name: String, targetSeconds: Int,
         segments: [RacePaceSegment] = [], strategy: RacePaceStrategy = .even,
         halfDifferenceSeconds: Int = 0, kickDistanceKm: Double = 0,
         kickGainSecondsPerKm: Int = 0) {
        self.id = id
        self.order = order
        self.name = name
        self.targetSeconds = targetSeconds
        self.segments = segments
        self.strategy = strategy
        self.halfDifferenceSeconds = halfDifferenceSeconds
        self.kickDistanceKm = kickDistanceKm
        self.kickGainSecondsPerKm = kickGainSecondsPerKm
    }

    private enum CodingKeys: String, CodingKey {
        case id, order, name, targetSeconds, segments, strategy
        case halfDifferenceSeconds, kickDistanceKm, kickGainSecondsPerKm
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(UUID.self, forKey: .id)
        order = try values.decode(Int.self, forKey: .order)
        name = try values.decode(String.self, forKey: .name)
        targetSeconds = try values.decode(Int.self, forKey: .targetSeconds)
        segments = try values.decodeIfPresent([RacePaceSegment].self, forKey: .segments) ?? []
        strategy = if values.contains(.strategy) {
            try values.decode(RacePaceStrategy.self, forKey: .strategy)
        } else {
            segments.isEmpty ? .even : .custom
        }
        halfDifferenceSeconds = try values.decodeIfPresent(Int.self, forKey: .halfDifferenceSeconds) ?? 0
        kickDistanceKm = try values.decodeIfPresent(Double.self, forKey: .kickDistanceKm) ?? 0
        kickGainSecondsPerKm = try values.decodeIfPresent(Int.self, forKey: .kickGainSecondsPerKm) ?? 0
    }
}

enum RacePaceStrategy: String, CaseIterable, Codable {
    case even, negative, positive, custom

    var title: String {
        switch self {
        case .even: String(localized: "イーブン")
        case .negative: String(localized: "ネガティブ")
        case .positive: String(localized: "ポジティブ")
        case .custom: String(localized: "区間別カスタム")
        }
    }
}

struct RacePaceSegment: Identifiable, Codable, Equatable {
    let id: UUID
    var order: Int
    var startDistanceKm: Double
    var endDistanceKm: Double
    var targetSeconds: Int

    init(id: UUID = UUID(), order: Int, startDistanceKm: Double,
         endDistanceKm: Double, targetSeconds: Int) {
        self.id = id
        self.order = order
        self.startDistanceKm = startDistanceKm
        self.endDistanceKm = endDistanceKm
        self.targetSeconds = targetSeconds
    }
}

struct RaceFuelingEvent: Identifiable, Codable, Equatable {
    let id: UUID
    var order: Int
    var name: String
    var quantity: Int
    var distanceKm: Double?
    var elapsedSeconds: Int?
    var checkpointID: UUID?
    var kind: RaceFuelingKind
    var carbohydrateGramsPerItem: Double?
    var containsCaffeine: Bool
    var note: String
    var pickup: RaceFuelingPickup

    init(id: UUID = UUID(), order: Int, name: String, quantity: Int,
         distanceKm: Double? = nil, elapsedSeconds: Int? = nil, checkpointID: UUID? = nil,
         kind: RaceFuelingKind = .gel, carbohydrateGramsPerItem: Double? = nil,
         containsCaffeine: Bool = false, note: String = "", pickup: RaceFuelingPickup = .carry) {
        self.id = id
        self.order = order
        self.name = name
        self.quantity = quantity
        self.distanceKm = distanceKm
        self.elapsedSeconds = elapsedSeconds
        self.checkpointID = checkpointID
        self.kind = kind
        self.carbohydrateGramsPerItem = carbohydrateGramsPerItem
        self.containsCaffeine = containsCaffeine
        self.note = note
        self.pickup = pickup
    }

    private enum CodingKeys: String, CodingKey {
        case id, order, name, quantity, distanceKm, elapsedSeconds, checkpointID
        case kind, carbohydrateGramsPerItem, containsCaffeine, note, pickup
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(UUID.self, forKey: .id)
        order = try values.decode(Int.self, forKey: .order)
        name = try values.decode(String.self, forKey: .name)
        quantity = try values.decode(Int.self, forKey: .quantity)
        distanceKm = try values.decodeIfPresent(Double.self, forKey: .distanceKm)
        elapsedSeconds = try values.decodeIfPresent(Int.self, forKey: .elapsedSeconds)
        checkpointID = try values.decodeIfPresent(UUID.self, forKey: .checkpointID)
        kind = try values.decodeIfPresent(RaceFuelingKind.self, forKey: .kind) ?? .gel
        carbohydrateGramsPerItem = try values.decodeIfPresent(Double.self, forKey: .carbohydrateGramsPerItem)
        containsCaffeine = try values.decodeIfPresent(Bool.self, forKey: .containsCaffeine) ?? false
        note = try values.decodeIfPresent(String.self, forKey: .note) ?? ""
        pickup = try values.decodeIfPresent(RaceFuelingPickup.self, forKey: .pickup) ?? .carry
    }
}

enum RaceFuelingKind: String, CaseIterable, Codable {
    case gel, drink, salt, solid, other

    var title: String {
        switch self {
        case .gel: String(localized: "ジェル")
        case .drink: String(localized: "ドリンク")
        case .salt: String(localized: "塩分")
        case .solid: String(localized: "固形食")
        case .other: String(localized: "その他")
        }
    }
}

enum RaceFuelingPickup: String, CaseIterable, Codable {
    case carry, dropBag, onsite, support

    var title: String {
        switch self {
        case .carry: String(localized: "持参")
        case .dropBag: String(localized: "ドロップバッグ")
        case .onsite: String(localized: "現地受取")
        case .support: String(localized: "サポート受取")
        }
    }
}

extension RacePlan {
    mutating func normalizeFuelingEvents() {
        for index in fuelingEvents.indices where fuelingEvents[index].checkpointID != nil {
            if let checkpoint = checkpoints.first(where: { $0.id == fuelingEvents[index].checkpointID }) {
                fuelingEvents[index].distanceKm = checkpoint.distanceKm
            } else {
                fuelingEvents[index].checkpointID = nil
            }
        }
    }

    var selectedPacePlan: RacePacePlan? {
        pacePlans.first { $0.id == selectedPacePlanID }
    }

    var activeTargetSeconds: Int {
        selectedPacePlan?.targetSeconds
            ?? RacePlanCalculator.targetDurationSeconds(hours: targetHours, minutes: targetMinutes)
    }

    func normalizedFinishCheckpoint(_ checkpoint: RaceCheckpoint) -> RaceCheckpoint {
        guard checkpoint.kind == .finish else { return checkpoint }

        var normalizedCheckpoint = checkpoint
        normalizedCheckpoint.distanceKm = distanceKm
        if normalizedCheckpoint.plannedElapsedSeconds != nil {
            normalizedCheckpoint.plannedElapsedSeconds = targetHours * 3_600 + targetMinutes * 60
        }
        return normalizedCheckpoint
    }

    mutating func normalizeFinishCheckpoints() {
        for index in checkpoints.indices where checkpoints[index].kind == .finish {
            checkpoints[index] = normalizedFinishCheckpoint(checkpoints[index])
        }
    }

    mutating func moveCutoffTimes(from previousStartTime: Date, to newStartTime: Date) {
        checkpoints.moveCutoffTimes(from: previousStartTime, to: newStartTime)
    }
}

extension Array where Element == RaceCheckpoint {
    mutating func moveCutoffTimes(from previousStartTime: Date, to newStartTime: Date) {
        let offset = newStartTime.timeIntervalSince(previousStartTime)
        guard offset != 0 else { return }

        for index in indices where self[index].cutoffTime != nil {
            self[index].cutoffTime = self[index].cutoffTime?.addingTimeInterval(offset)
        }
    }
}

extension RacePlan {
    static var defaultChecklistItems: [ChecklistItem] {
        let items = [
            ChecklistItem(title: String(localized: "ランニングシューズ"), category: ChecklistCategory.gear.rawValue),
            ChecklistItem(title: String(localized: "ウェア"), category: ChecklistCategory.gear.rawValue),
            ChecklistItem(title: String(localized: "ゼッケン"), category: ChecklistCategory.registration.rawValue),
            ChecklistItem(title: String(localized: "計測チップ"), category: ChecklistCategory.registration.rawValue),
            ChecklistItem(title: String(localized: "ランニングウォッチ"), category: ChecklistCategory.gear.rawValue),
            ChecklistItem(title: String(localized: "補給ジェル"), category: ChecklistCategory.fueling.rawValue),
            ChecklistItem(title: String(localized: "塩タブレット"), category: ChecklistCategory.fueling.rawValue),
            ChecklistItem(title: String(localized: "着替え"), category: ChecklistCategory.afterFinish.rawValue),
            ChecklistItem(title: String(localized: "タオル"), category: ChecklistCategory.afterFinish.rawValue),
            ChecklistItem(title: String(localized: "モバイルバッテリー"), category: ChecklistCategory.gear.rawValue)
        ]
        return items.enumerated().map { index, item in
            var orderedItem = item
            orderedItem.order = index
            return orderedItem
        }
    }
}

/// An explicit cleanup for advanced data invalidated by free basic edits.
/// Nothing changes in the saved race until the user confirms and saves.
struct RacePlanBasicEditCleanup {
    let removedCheckpoints: [RaceCheckpoint]
    let clearedCheckpointTimes: [RaceCheckpoint]
    let removedFuelingEvents: [RaceFuelingEvent]

    init(original: RacePlan, candidate: RacePlan) {
        let distanceShortened = original.distanceKm.isFinite && candidate.distanceKm.isFinite
            && (1...200).contains(candidate.distanceKm)
            && candidate.distanceKm < original.distanceKm - 0.000_001
        let originalTarget = original.targetHours * 3_600 + original.targetMinutes * 60
        let candidateTarget = candidate.targetHours * 3_600 + candidate.targetMinutes * 60
        let candidateFuelingTarget = candidate.activeTargetSeconds
        let targetShortened = candidateTarget > 0 && candidateTarget < originalTarget

        // A finish follows the basic distance automatically. A regular point
        // at the new finish must be removed because only a finish can sit there.
        removedCheckpoints = distanceShortened ? candidate.checkpoints.filter {
            $0.kind != .finish && $0.distanceKm >= candidate.distanceKm - 0.000_001
        } : []
        let removedCheckpointIDs = Set(removedCheckpoints.map(\.id))
        clearedCheckpointTimes = targetShortened ? candidate.checkpoints.filter {
            $0.kind != .finish && !removedCheckpointIDs.contains($0.id)
                && $0.plannedElapsedSeconds.map { $0 >= candidateTarget } == true
        } : []
        removedFuelingEvents = candidate.fuelingEvents.filter { event in
            if let checkpointID = event.checkpointID {
                return removedCheckpointIDs.contains(checkpointID)
            }
            return (distanceShortened && event.distanceKm.map { $0 > candidate.distanceKm } == true)
                || (targetShortened && event.elapsedSeconds.map { $0 > candidateFuelingTarget } == true)
        }
    }

    var isEmpty: Bool {
        removedCheckpoints.isEmpty && clearedCheckpointTimes.isEmpty && removedFuelingEvents.isEmpty
    }

    func applying(to candidate: RacePlan) -> RacePlan {
        var updated = candidate
        let removedCheckpointIDs = Set(removedCheckpoints.map(\.id))
        let clearedTimeIDs = Set(clearedCheckpointTimes.map(\.id))
        let removedFuelingIDs = Set(removedFuelingEvents.map(\.id))
        updated.checkpoints.removeAll { removedCheckpointIDs.contains($0.id) }
        for index in updated.checkpoints.indices {
            updated.checkpoints[index].order = index
            if clearedTimeIDs.contains(updated.checkpoints[index].id) {
                updated.checkpoints[index].plannedElapsedSeconds = nil
            }
        }
        updated.fuelingEvents.removeAll { removedFuelingIDs.contains($0.id) }
        for index in updated.fuelingEvents.indices { updated.fuelingEvents[index].order = index }
        updated.normalizePacePlans()
        return updated
    }
}

/// A manually recorded problem or intake; missing location is allowed.
struct FuelingReviewEntry: Identifiable, Codable, Equatable {
    let id: UUID
    var kind: Kind
    var details: String
    var distanceKm: Double?

    enum Kind: String, Codable, CaseIterable {
        case problem, intake
        var title: String {
            switch self {
            case .problem: String(localized: "振り返りの問題")
            case .intake: String(localized: "実際の補給")
            }
        }
    }
    init(id: UUID = UUID(), kind: Kind, details: String = "", distanceKm: Double? = nil) {
        self.id = id
        self.kind = kind
        self.details = details
        self.distanceKm = distanceKm
    }
}
