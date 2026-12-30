import Foundation

struct ChecklistItem: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var isChecked: Bool
    var order: Int
    var category: String?
    var isRequired: Bool
    var dueDate: Date?
    var dueTiming: ChecklistDueTiming?

    init(
        id: UUID = UUID(),
        title: String,
        isChecked: Bool = false,
        order: Int = 0,
        category: String? = nil,
        isRequired: Bool = false,
        dueDate: Date? = nil,
        dueTiming: ChecklistDueTiming? = nil
    ) {
        self.id = id
        self.title = title
        self.isChecked = isChecked
        self.order = order
        self.category = category
        self.isRequired = isRequired
        self.dueDate = dueDate
        self.dueTiming = dueTiming
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, isChecked, order, category, isRequired, dueDate, dueTiming
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(UUID.self, forKey: .id)
        title = try values.decode(String.self, forKey: .title)
        isChecked = try values.decodeIfPresent(Bool.self, forKey: .isChecked) ?? false
        order = try values.decodeIfPresent(Int.self, forKey: .order) ?? 0
        category = try values.decodeIfPresent(String.self, forKey: .category)
        isRequired = try values.decodeIfPresent(Bool.self, forKey: .isRequired) ?? false
        dueDate = try values.decodeIfPresent(Date.self, forKey: .dueDate)
        dueTiming = try values.decodeIfPresent(ChecklistDueTiming.self, forKey: .dueTiming)
    }

    func resolvedDueDate(for plan: RacePlan, calendar: Calendar = .current) -> Date? {
        switch dueTiming {
        case .dayBefore:
            guard let priorDay = calendar.date(byAdding: .day, value: -1, to: plan.startTime) else { return nil }
            return calendar.date(bySettingHour: 20, minute: 0, second: 0, of: priorDay)
        case .raceMorning:
            return calendar.date(byAdding: .hour, value: -2, to: plan.startTime)
        case nil:
            return dueDate
        }
    }
}

enum ChecklistCategory: String, CaseIterable, Codable {
    case gear, registration, travel, fueling, raceMorning, afterFinish, other

    var title: String {
        switch self {
        case .gear: String(localized: "持ち物")
        case .registration: String(localized: "手続き")
        case .travel: String(localized: "移動")
        case .fueling: String(localized: "補給")
        case .raceMorning: String(localized: "当日朝")
        case .afterFinish: String(localized: "ゴール後")
        case .other: String(localized: "その他")
        }
    }
}

enum ChecklistDueTiming: String, CaseIterable, Codable {
    case dayBefore, raceMorning

    var title: String {
        switch self {
        case .dayBefore: String(localized: "前日20:00まで")
        case .raceMorning: String(localized: "スタート2時間前まで")
        }
    }
}

/// Optional examples, not weather detection or recommendations.
enum WinterRainPreparationPreset: CaseIterable {
    case cold, rain

    private var examples: [(ja: String, en: String, key: String)] {
        switch self {
        case .cold:
            [("手袋", "Gloves", "preparation.weather.gloves"),
             ("防寒着", "Warm layer", "preparation.weather.warm_layer"),
             ("待機用の上着", "Pre-start jacket", "preparation.weather.start_jacket")]
        case .rain:
            [("雨具", "Rain gear", "preparation.weather.rain_gear"),
             ("着替え用の乾いた服", "Dry change of clothes", "preparation.weather.dry_clothes")]
        }
    }

    func addingExamples(to items: [ChecklistItem]) -> [ChecklistItem] {
        var result = items
        var titles = Set(items.map { Self.normalized($0.title) })
        for example in examples {
            let title = String(localized: String.LocalizationValue(example.key))
            let aliases = [example.ja, example.en, title].map(Self.normalized)
            guard titles.isDisjoint(with: aliases) else { continue }
            result.append(ChecklistItem(title: title, order: (result.map(\.order).max() ?? -1) + 1,
                                        category: ChecklistCategory.gear.rawValue))
            titles.formUnion(aliases)
        }
        return result
    }

    private static func normalized(_ title: String) -> String {
        title.trimmingCharacters(in: .whitespacesAndNewlines).folding(
            options: [.caseInsensitive, .widthInsensitive], locale: nil)
    }
}
