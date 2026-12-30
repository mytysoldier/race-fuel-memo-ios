import Foundation

enum RacePreparationStep: String, CaseIterable, Codable, Identifiable {
    case basic, pace, checkpoints, fueling, checklist, output
    var id: String { rawValue }
    var title: String {
        switch self {
        case .basic: String(localized: "大会情報")
        case .pace: String(localized: "ペース")
        case .checkpoints: String(localized: "通過地点")
        case .fueling: String(localized: "補給")
        case .checklist: String(localized: "持ち物・準備")
        case .output: String(localized: "確認・出力")
        }
    }
    var guidance: String {
        switch self {
        case .basic: String(localized: "大会名・開催日・スタート・距離を入力しましょう。")
        case .pace: String(localized: "目標タイムを決めましょう。基本の均等ペースだけでも作成できます。")
        case .checkpoints: String(localized: "Proでは関門・給水所を追加できます。未設定でも5kmごとの通過時間を無料で表示します。")
        case .fueling: String(localized: "携行するジェル、または詳細な補給・給水を設定しましょう。")
        case .checklist: String(localized: "必須の持ち物を確認しましょう。チェックは保存後も変更できます。")
        case .output: String(localized: "計画を保存しましょう。Proでは準備状況の確認とRace Card出力も利用できます。注意が残っていても保存できます。")
        }
    }
}

struct RacePreparationStatus: Identifiable {
    enum State { case ready, unset, attention }
    let step: RacePreparationStep
    let state: State
    let detail: String
    var id: String { step.rawValue }
    var label: String {
        switch state {
        case .ready: String(localized: "入力済み")
        case .unset: String(localized: "未設定")
        case .attention: String(localized: "注意")
        }
    }
}

/// Readiness is advisory. Optional advanced features never block a basic plan.
struct RacePreparation {
    let statuses: [RacePreparationStatus]
    var nextStep: RacePreparationStep {
        statuses.first {
            $0.state == .attention
                || (($0.step == .basic || $0.step == .pace) && $0.state == .unset)
        }?.step
            ?? statuses.first {
                ($0.step == .fueling || $0.step == .checklist) && $0.state == .unset
            }?
            .step
            ?? .output
    }

    init(plan: RacePlan) {
        let hasName = !plan.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let validDistance = plan.distanceKm.isFinite && (1...200).contains(plan.distanceKm)
        let validTarget =
            (0...240).contains(plan.targetHours) && (0..<60).contains(plan.targetMinutes)
            && plan.targetHours * 3600 + plan.targetMinutes * 60 > 0
        var items: [RacePreparationStatus] = []
        items.append(
            .init(
                step: .basic, state: hasName && validDistance ? .ready : .unset,
                detail: !hasName
                    ? String(localized: "大会名を入力してください。")
                    : !validDistance
                        ? String(localized: "距離を1〜200kmで入力してください。") : String(localized: "大会名・日時・距離を設定済み")))
        let paceError = RacePacePlanCalculator.validationError(for: plan)
        items.append(
            .init(
                step: .pace, state: !validTarget ? .unset : paceError != nil ? .attention : .ready,
                detail: !validTarget
                    ? String(localized: "目標タイムを入力してください。")
                    : paceError
                        ?? (plan.pacePlans.isEmpty
                            ? String(localized: "基本の均等ペースを使用") : String(format: String(localized: "preparation.plans"), plan.pacePlans.count))))

        // Validate course and compute cutoff margins independently of fueling errors.
        var coursePlan = plan
        coursePlan.fuelingEvents = []
        let courseError =
            validDistance && validTarget && paceError == nil
            ? RaceCheckpointValidator.error(for: coursePlan) : nil
        let exceeded =
            courseError == nil && validDistance && validTarget && paceError == nil
            ? RacePlanCalculator.checkpointSchedules(for: coursePlan).filter {
                ($0.cutoffMarginSeconds ?? 0) < 0
            } : []
        let needsCourseRecalculation =
            !plan.checkpoints.isEmpty
            && (!validDistance || !validTarget || paceError != nil)
        items.append(
            .init(
                step: .checkpoints,
                state: courseError != nil || !exceeded.isEmpty || needsCourseRecalculation
                    ? .attention : plan.checkpoints.isEmpty ? .unset : .ready,
                detail: needsCourseRecalculation
                    ? String(localized: "大会情報・ペースを修正すると通過時刻と関門を確認できます。")
                    : courseError
                        ?? (!exceeded.isEmpty
                            ? String(localized: "関門超過: ") + exceeded.map { $0.checkpoint.name }.joined(separator: String(localized: "list.separator"))
                            : plan.checkpoints.isEmpty
                                ? String(localized: "任意・5kmごとの通過時間を使用") : String(format: String(localized: "preparation.checkpoints"), plan.checkpoints.count))))
        let fuelingError = RaceFuelingPlanCalculator.validationError(for: plan)
        let hasFuel = !plan.fuelingEvents.isEmpty || plan.gelCount > 0
        items.append(
            .init(
                step: .fueling, state: fuelingError != nil ? .attention : hasFuel ? .ready : .unset,
                detail: fuelingError ?? (hasFuel ? String(localized: "補給を設定済み") : String(localized: "補給未設定・必要な補給と給水を確認してください。"))))
        let required = plan.checklistItems.filter { $0.isRequired && !$0.isChecked }
        items.append(
            .init(
                step: .checklist,
                state: !required.isEmpty
                    ? .attention : plan.checklistItems.isEmpty ? .unset : .ready,
                detail: !required.isEmpty
                    ? String(format: String(localized: "preparation.required"), required.count) + required.map(\.title).joined(separator: String(localized: "list.separator"))
                    : plan.checklistItems.isEmpty
                        ? String(localized: "持ち物・準備項目が未設定") : String(format: String(localized: "preparation.items"), plan.checklistItems.count)))
        let canOutput =
            hasName && validDistance && validTarget
            && RaceCheckpointValidator.error(for: plan) == nil
        items.append(
            .init(
                step: .output, state: canOutput ? .ready : .unset,
                detail: canOutput ? String(localized: "Race Cardを確認・出力できます") : String(localized: "大会情報と入力エラーを修正してください。")))
        statuses = items
    }
}

/// Store raw input separately from RacePlan: decoding RacePlan normalizes advanced
/// settings, which would lose invalid or unfinished input in a creation draft.
struct RaceCreationDraft: Codable, Equatable {
    var id: UUID
    var name: String
    var raceDate: Date
    var startTime: Date
    var distanceKm: Double
    var usesCustomDistance: Bool
    var customDistanceKm: Double
    var targetHours: Int
    var targetMinutes: Int
    var gelNames: [String]
    var memo: String
    var checkpoints: [RaceCheckpoint]
    var pacePlans: [RacePacePlan]
    var selectedPacePlanID: UUID?
    var fuelingEvents: [RaceFuelingEvent]
    var checklistItems: [ChecklistItem]
    var checklistNotificationsEnabled: Bool
    var step: RacePreparationStep
    var isGuided: Bool
    /// Persist the advanced edit marker across relaunch, without altering input.
    /// Older drafts have no marker and remain readable.
    var editedProFeature: ProFeature? = nil
    var privatePreparationMemo: String? = nil
}
