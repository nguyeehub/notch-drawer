import Foundation

struct ShelfOrder: Codable, Equatable {
    var main: [String] = []
    var hidden: [String] = []

    mutating func include(_ ids: [String]) {
        var known = Set(main + hidden)
        for id in ids where known.insert(id).inserted { main.append(id) }
    }

    mutating func move(_ id: String, toHidden: Bool, target: String?, after: Bool) {
        guard id != target else { return }
        main.removeAll { $0 == id }
        hidden.removeAll { $0 == id }
        var section = toHidden ? hidden : main
        if let target, let index = section.firstIndex(of: target) {
            section.insert(id, at: index + (after ? 1 : 0))
        } else {
            section.append(id)
        }
        if toHidden { hidden = section } else { main = section }
    }

    static func load(_ defaults: UserDefaults = .standard) -> ShelfOrder {
        guard let data = defaults.data(forKey: "shelfOrder"),
              let value = try? JSONDecoder().decode(Self.self, from: data) else { return ShelfOrder() }
        return value
    }

    func save(_ defaults: UserDefaults = .standard) {
        defaults.set(try? JSONEncoder().encode(self), forKey: "shelfOrder")
    }

    static func isSystem(_ bundle: String?, path: String?) -> Bool {
        bundle?.lowercased().hasPrefix("com.apple.") == true || path?.hasPrefix("/System/") == true
    }
}
