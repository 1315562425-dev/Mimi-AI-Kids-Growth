import Foundation

extension ChildProfile {
    var growthDaysSinceBirth: Int {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: birthday)
        let end = calendar.startOfDay(for: Date())
        let days = calendar.dateComponents([.day], from: start, to: end).day ?? 0
        return max(0, days)
    }

    var ageInMonthsNow: Int {
        let calendar = Calendar.current
        let comps = calendar.dateComponents([.year, .month], from: birthday, to: Date())
        let months = (comps.year ?? 0) * 12 + (comps.month ?? 0)
        return max(0, months)
    }

    var formattedAge: String {
        let calendar = Calendar.current
        let comps = calendar.dateComponents([.year, .month, .day], from: birthday, to: Date())
        let years = max(0, comps.year ?? 0)
        let months = max(0, comps.month ?? 0)
        let days = max(0, comps.day ?? 0)

        if years > 0 {
            return "\(years)岁\(months)个月"
        } else if months > 0 {
            return "\(months)个月\(days)天"
        } else {
            return "\(days)天"
        }
    }

    var daysUntilNextBirthday: Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var nextComps = calendar.dateComponents([.month, .day], from: birthday)
        nextComps.year = calendar.component(.year, from: today)

        guard var nextBirthday = calendar.date(from: nextComps) else { return 0 }
        if nextBirthday < today {
            nextComps.year = (nextComps.year ?? 2026) + 1
            nextBirthday = calendar.date(from: nextComps) ?? today
        }
        return max(0, calendar.dateComponents([.day], from: today, to: nextBirthday).day ?? 0)
    }

    var orderedHomeCards: [HomeCardType] {
        guard let json = homeCardOrderJSON,
              let data = json.data(using: .utf8),
              let raw = try? JSONDecoder().decode([String].self, from: data) else {
            return HomeCardType.allCases
        }
        var result = raw.compactMap { HomeCardType(rawValue: $0) }
        for card in HomeCardType.allCases where !result.contains(card) {
            result.append(card)
        }
        return result
    }

    var hiddenHomeCards: Set<HomeCardType> {
        guard let json = hiddenHomeCardsJSON,
              let data = json.data(using: .utf8),
              let raw = try? JSONDecoder().decode([String].self, from: data) else {
            return []
        }
        return Set(raw.compactMap { HomeCardType(rawValue: $0) })
    }

    func updateHomeCardConfig(order: [HomeCardType], hidden: Set<HomeCardType>) {
        if let orderData = try? JSONEncoder().encode(order.map(\.rawValue)) {
            homeCardOrderJSON = String(data: orderData, encoding: .utf8)
        }
        if let hiddenData = try? JSONEncoder().encode(hidden.map(\.rawValue)) {
            hiddenHomeCardsJSON = String(data: hiddenData, encoding: .utf8)
        }
        updatedAt = Date()
    }
}
