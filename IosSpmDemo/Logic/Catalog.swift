import Foundation

/// One thing in the demo catalog. Everything is local and fixed, so screens
/// and tests always see the same 30 items in the same order.
struct CatalogItem: Identifiable, Equatable, Hashable {
    enum Category: String, CaseIterable {
        case tools
        case garden
        case kitchen
        case office
        case outdoor

        var title: String { rawValue.capitalized }
    }

    let id: Int
    let name: String
    let category: Category
    let priceCents: Int
    /// 1 through 5.
    let rating: Int
    /// An SF Symbol name.
    let symbol: String
}

enum CatalogSort: String, CaseIterable, Identifiable {
    case name
    case price
    case rating

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

enum Catalog {
    static let items: [CatalogItem] = [
        CatalogItem(id: 1, name: "Anchor Bolt", category: .tools, priceCents: 249, rating: 4, symbol: "wrench"),
        CatalogItem(id: 2, name: "Bamboo Rake", category: .garden, priceCents: 1899, rating: 3, symbol: "leaf"),
        CatalogItem(id: 3, name: "Cast Iron Pan", category: .kitchen, priceCents: 3450, rating: 5, symbol: "frying.pan"),
        CatalogItem(id: 4, name: "Desk Lamp", category: .office, priceCents: 2999, rating: 4, symbol: "lamp.desk"),
        CatalogItem(id: 5, name: "Espresso Cups", category: .kitchen, priceCents: 1250, rating: 4, symbol: "cup.and.saucer"),
        CatalogItem(id: 6, name: "Folding Chair", category: .outdoor, priceCents: 4500, rating: 3, symbol: "chair"),
        CatalogItem(id: 7, name: "Garden Hose", category: .garden, priceCents: 2675, rating: 2, symbol: "drop"),
        CatalogItem(id: 8, name: "Hand Saw", category: .tools, priceCents: 1999, rating: 4, symbol: "hammer"),
        CatalogItem(id: 9, name: "Ink Pens", category: .office, priceCents: 799, rating: 5, symbol: "pencil"),
        CatalogItem(id: 10, name: "Jam Jars", category: .kitchen, priceCents: 999, rating: 3, symbol: "takeoutbag.and.cup.and.straw"),
        CatalogItem(id: 11, name: "Kneeling Pad", category: .garden, priceCents: 1499, rating: 4, symbol: "square"),
        CatalogItem(id: 12, name: "Lantern", category: .outdoor, priceCents: 3299, rating: 5, symbol: "lightbulb"),
        CatalogItem(id: 13, name: "Measuring Tape", category: .tools, priceCents: 899, rating: 4, symbol: "ruler"),
        CatalogItem(id: 14, name: "Notebook", category: .office, priceCents: 450, rating: 3, symbol: "book"),
        CatalogItem(id: 15, name: "Olive Oil Bottle", category: .kitchen, priceCents: 1575, rating: 2, symbol: "drop.fill"),
        CatalogItem(id: 16, name: "Picnic Blanket", category: .outdoor, priceCents: 2200, rating: 4, symbol: "square.grid.3x3"),
        CatalogItem(id: 17, name: "Quick Clamp", category: .tools, priceCents: 1150, rating: 3, symbol: "paperclip"),
        CatalogItem(id: 18, name: "Rain Gauge", category: .garden, priceCents: 650, rating: 2, symbol: "cloud.rain"),
        CatalogItem(id: 19, name: "Sticky Notes", category: .office, priceCents: 325, rating: 4, symbol: "note.text"),
        CatalogItem(id: 20, name: "Tea Kettle", category: .kitchen, priceCents: 4199, rating: 5, symbol: "flame"),
        CatalogItem(id: 21, name: "Utility Knife", category: .tools, priceCents: 1325, rating: 4, symbol: "scissors"),
        CatalogItem(id: 22, name: "Vegetable Seeds", category: .garden, priceCents: 375, rating: 5, symbol: "carrot"),
        CatalogItem(id: 23, name: "Water Bottle", category: .outdoor, priceCents: 1800, rating: 4, symbol: "waterbottle"),
        CatalogItem(id: 24, name: "Xylophone Mallet", category: .office, priceCents: 1099, rating: 1, symbol: "music.note"),
        CatalogItem(id: 25, name: "Yard Cart", category: .garden, priceCents: 8999, rating: 3, symbol: "cart"),
        CatalogItem(id: 26, name: "Zip Ties", category: .tools, priceCents: 599, rating: 4, symbol: "link"),
        CatalogItem(id: 27, name: "Crème Brûlée Torch", category: .kitchen, priceCents: 2799, rating: 4, symbol: "flame.fill"),
        CatalogItem(id: 28, name: "Café Table", category: .outdoor, priceCents: 12900, rating: 3, symbol: "table.furniture"),
        CatalogItem(id: 29, name: "Paper Shredder", category: .office, priceCents: 5999, rating: 2, symbol: "doc"),
        CatalogItem(id: 30, name: "Tent Stakes", category: .outdoor, priceCents: 899, rating: 4, symbol: "tent"),
    ]

    static func item(id: Int) -> CatalogItem? {
        items.first { $0.id == id }
    }

    /// Case- and accent-insensitive search. Every word in the query has to
    /// appear in the item's name or its category title.
    static func filter(
        _ items: [CatalogItem],
        query: String,
        category: CatalogItem.Category? = nil
    ) -> [CatalogItem] {
        let words = TextFolding.fold(query)
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)
        return items.filter { item in
            if let category, item.category != category { return false }
            if words.isEmpty { return true }
            let haystack = TextFolding.fold(item.name + " " + item.category.title)
            return words.allSatisfy { haystack.contains($0) }
        }
    }

    /// Sorting is stable: ties always fall back to the item id.
    static func sort(_ items: [CatalogItem], by sort: CatalogSort) -> [CatalogItem] {
        items.sorted { lhs, rhs in
            switch sort {
            case .name:
                let l = TextFolding.fold(lhs.name)
                let r = TextFolding.fold(rhs.name)
                return l == r ? lhs.id < rhs.id : l < r
            case .price:
                return lhs.priceCents == rhs.priceCents ? lhs.id < rhs.id : lhs.priceCents < rhs.priceCents
            case .rating:
                return lhs.rating == rhs.rating ? lhs.id < rhs.id : lhs.rating > rhs.rating
            }
        }
    }

    static func countLabel(_ count: Int) -> String {
        count == 1 ? "1 item" : "\(count) items"
    }

    static func totalCents(_ items: [CatalogItem]) -> Int {
        items.reduce(0) { $0 + $1.priceCents }
    }

    static func countsByCategory(_ items: [CatalogItem]) -> [CatalogItem.Category: Int] {
        Dictionary(grouping: items, by: \.category).mapValues(\.count)
    }
}

enum TextFolding {
    /// Lowercases and strips accents without depending on the device locale.
    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .lowercased()
    }
}
