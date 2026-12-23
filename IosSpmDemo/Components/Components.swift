import SwiftUI

/// Small views shared by the screens. Each one is plain SwiftUI (no UIKit
/// backed controls) so it also renders off screen for the picture tests.

struct RatingStars: View {
    let rating: Int
    var size: CGFloat = 12

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { index in
                Image(systemName: index <= rating ? "star.fill" : "star")
                    .font(.system(size: size))
                    .foregroundStyle(index <= rating ? Color.orange : Color.gray.opacity(0.5))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(rating) of 5 stars")
    }
}

struct PriceTag: View {
    let cents: Int

    var body: some View {
        Text(PriceFormatter.format(cents: cents))
            .font(.system(size: 15, weight: .semibold).monospacedDigit())
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Color.green.opacity(0.15), in: RoundedRectangle(cornerRadius: 6))
            .foregroundStyle(Color(red: 0.1, green: 0.45, blue: 0.2))
    }
}

struct CategoryChip: View {
    let category: CatalogItem.Category

    var body: some View {
        Text(category.title)
            .font(.system(size: 12, weight: .medium))
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(Capsule().fill(Color.gray.opacity(0.15)))
            .foregroundStyle(Color.primary)
    }
}

struct ItemIcon: View {
    let symbol: String
    var side: CGFloat = 36

    var body: some View {
        RoundedRectangle(cornerRadius: side * 0.25)
            .fill(Color.blue.opacity(0.12))
            .frame(width: side, height: side)
            .overlay(
                Image(systemName: symbol)
                    .font(.system(size: side * 0.45))
                    .foregroundStyle(Color.blue)
            )
    }
}

struct ItemRowView: View {
    let item: CatalogItem
    var showPrice = true
    var compact = false

    var body: some View {
        HStack(spacing: 12) {
            ItemIcon(symbol: item.symbol, side: compact ? 28 : 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Color.primary)
                if !compact {
                    HStack(spacing: 6) {
                        CategoryChip(category: item.category)
                        RatingStars(rating: item.rating, size: 10)
                    }
                }
            }
            Spacer(minLength: 8)
            if showPrice {
                PriceTag(cents: item.priceCents)
            }
        }
        .padding(.vertical, compact ? 2 : 4)
    }
}

struct CounterBadge: View {
    let value: Int

    var body: some View {
        Text("\(value)")
            .font(.system(size: 56, weight: .light).monospacedDigit())
            .frame(minWidth: 120, minHeight: 90)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(value < 0 ? Color.red : Color.primary.opacity(0.25), lineWidth: 2)
            )
            .foregroundStyle(value < 0 ? Color.red : Color.primary)
    }
}

struct ProgressRing: View {
    /// 0...1
    let progress: Double
    var lineWidth: CGFloat = 10

    var body: some View {
        ZStack {
            Circle().stroke(Color.gray.opacity(0.2), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(Color.indigo, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int((min(max(progress, 0), 1) * 100).rounded()))%")
                .font(.system(size: 20, weight: .semibold).monospacedDigit())
        }
        .padding(lineWidth / 2)
    }
}

struct PasswordStrengthMeter: View {
    let strength: PasswordStrength

    private var color: Color {
        switch strength {
        case .weak: return .red
        case .fair: return .orange
        case .strong: return .green
        }
    }

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { index in
                    Capsule()
                        .fill(index <= strength.rawValue ? color : Color.gray.opacity(0.2))
                        .frame(height: 6)
                }
            }
            Text(strength.title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(color)
                .frame(width: 52, alignment: .trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Password strength: \(strength.title)")
    }
}

struct ValidationMessage: View {
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: "exclamationmark.circle.fill")
            Text(text)
        }
        .font(.system(size: 13))
        .foregroundStyle(Color.red)
    }
}

struct EmptyStateView: View {
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 8) {
            Text("∅")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(Color.secondary)
            Text(title)
                .font(.system(size: 17, weight: .semibold))
            Text(message)
                .font(.system(size: 14))
                .foregroundStyle(Color.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
    }
}

struct SummaryCard: View {
    let title: String
    let value: String
    let caption: String
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.secondary)
            Text(value)
                .font(.system(size: 32, weight: .light).monospacedDigit())
            Text(caption)
                .font(.system(size: 12))
                .foregroundStyle(Color.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.08), radius: 3, y: 1)
        )
    }
}
