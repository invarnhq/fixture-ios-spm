import SwiftUI
import XCTest
@testable import IosSpmDemo

/// Picture comparisons of the app's small views. See PictureAssertions.swift
/// for how references are recorded.
@MainActor
final class PictureTests: XCTestCase {
    private let castIronPan = Catalog.item(id: 3)!
    private let cremeBruleeTorch = Catalog.item(id: 27)!

    func testRatingStars() {
        assertPicture(of: RatingStars(rating: 3, size: 18), named: "rating-stars-3", size: CGSize(width: 120, height: 30))
    }

    func testPriceTag() {
        assertPicture(of: PriceTag(cents: 123_456), named: "price-tag", size: CGSize(width: 120, height: 36))
    }

    func testCategoryChip() {
        assertPicture(of: CategoryChip(category: .kitchen), named: "category-chip", size: CGSize(width: 90, height: 28))
    }

    func testItemRowRegular() {
        assertPicture(of: ItemRowView(item: castIronPan).padding(.horizontal, 16),
                      named: "item-row-regular", size: CGSize(width: 360, height: 64))
    }

    func testItemRowCompactWithoutPrice() {
        assertPicture(of: ItemRowView(item: cremeBruleeTorch, showPrice: false, compact: true).padding(.horizontal, 16),
                      named: "item-row-compact", size: CGSize(width: 360, height: 44))
    }

    func testCounterBadgePositive() {
        assertPicture(of: CounterBadge(value: 42), named: "counter-badge-42", size: CGSize(width: 180, height: 120))
    }

    func testCounterBadgeNegative() {
        assertPicture(of: CounterBadge(value: -7), named: "counter-badge-minus-7", size: CGSize(width: 180, height: 120))
    }

    func testProgressRing() {
        assertPicture(of: ProgressRing(progress: 0.68), named: "progress-ring-68", size: CGSize(width: 120, height: 120))
    }

    func testPasswordStrengthMeter() {
        assertPicture(of: PasswordStrengthMeter(strength: .fair).padding(.horizontal, 12),
                      named: "password-strength-fair", size: CGSize(width: 260, height: 32))
    }

    func testEmptyState() {
        assertPicture(of: EmptyStateView(title: "No matches", message: "Nothing in the catalog matches “zzz”."),
                      named: "empty-state", size: CGSize(width: 320, height: 200))
    }
}
