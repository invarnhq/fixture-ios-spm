import SwiftUI

struct CatalogScreen: View {
    @EnvironmentObject private var settings: SettingsStore
    @State private var query = ""
    @State private var sort: CatalogSort = .name

    private var visibleItems: [CatalogItem] {
        Catalog.sort(Catalog.filter(Catalog.items, query: query), by: sort)
    }

    var body: some View {
        let items = visibleItems
        List {
            Section {
                TextField("Search items", text: $query)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("catalog.search")
                Picker("Sort", selection: $sort) {
                    ForEach(CatalogSort.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("catalog.sort")
                Text(Catalog.countLabel(items.count))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("catalog.count")
            }
            Section {
                if items.isEmpty {
                    EmptyStateView(title: "No matches", message: "Nothing in the catalog matches “\(query)”.")
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("catalog.empty")
                } else {
                    ForEach(items) { item in
                        NavigationLink {
                            ItemDetailScreen(item: item)
                        } label: {
                            ItemRowView(item: item, showPrice: settings.showPrices, compact: settings.compactRows)
                        }
                        .accessibilityIdentifier("catalog.row.\(item.id)")
                    }
                }
            }
        }
        .navigationTitle("Catalog")
    }
}

struct ItemDetailScreen: View {
    let item: CatalogItem
    @EnvironmentObject private var settings: SettingsStore
    @State private var isFavorite = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ItemIcon(symbol: item.symbol, side: 96)
                Text(item.name)
                    .font(.title2.weight(.semibold))
                    .accessibilityIdentifier("detail.name")
                CategoryChip(category: item.category)
                    .accessibilityIdentifier("detail.category")
                RatingStars(rating: item.rating, size: 18)
                    .accessibilityIdentifier("detail.rating")
                if settings.showPrices {
                    PriceTag(cents: item.priceCents)
                        .accessibilityIdentifier("detail.price")
                }
                Text("Item \(item.id) · /items/\(Slug.make(item.name))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("detail.slug")
                Button {
                    isFavorite.toggle()
                } label: {
                    Label(isFavorite ? "Remove from favorites" : "Add to favorites",
                          systemImage: isFavorite ? "heart.fill" : "heart")
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("detail.favorite")
            }
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle(item.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
