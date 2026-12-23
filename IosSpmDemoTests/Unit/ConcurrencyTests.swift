import XCTest
@testable import IosSpmDemo

final class ConcurrencyTests: XCTestCase {
    func testSumOfSquaresWithOneChunk() async {
        let result = await ParallelWork.sumOfSquares(Array(1...100), chunks: 1)
        XCTAssertEqual(result, 338_350)
    }

    func testSumOfSquaresWithManyChunks() async {
        let result = await ParallelWork.sumOfSquares(Array(1...100), chunks: 33)
        XCTAssertEqual(result, 338_350)
    }

    func testSumOfSquaresWithMoreChunksThanItems() async {
        let result = await ParallelWork.sumOfSquares([3, 4], chunks: 50)
        XCTAssertEqual(result, 25)
    }

    func testConcurrentMapOfNothing() async {
        let result = await ParallelWork.map([Int]()) { $0 }
        XCTAssertEqual(result, [])
    }

    func testConcurrentMapFormatsPrices() async {
        let cents = Catalog.items.map(\.priceCents)
        let formatted = await ParallelWork.map(cents) { PriceFormatter.format(cents: $0) }
        XCTAssertEqual(formatted, cents.map { PriceFormatter.format(cents: $0) })
    }

    func testActorUnderHeavyContention() async {
        let tally = TallyCounter()
        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<2000 {
                group.addTask { await tally.add(1) }
            }
        }
        let value = await tally.value
        XCTAssertEqual(value, 2000)
    }

    func testStateStreamFinalStateMatchesReducer() async {
        let actions: [CounterAction] = Array(repeating: .increment, count: 25) + [.setStep(10), .decrement, .undo, .undo]
        var last: CounterState?
        var count = 0
        for await state in CounterStateStream.states(from: actions) {
            last = state
            count += 1
        }
        XCTAssertEqual(count, actions.count)
        XCTAssertEqual(last, CounterReducer.reduce(CounterState(), actions))
    }

    func testStreamFromAProducerTask() async {
        let (stream, continuation) = AsyncStream<Int>.makeStream()
        let producer = Task {
            for value in 1...100 {
                continuation.yield(value)
                await Task.yield()
            }
            continuation.finish()
        }
        var total = 0
        for await value in stream { total += value }
        await producer.value
        XCTAssertEqual(total, 5050)
    }

    func testCancellationStopsWork() async {
        let worker = Task { () -> Int in
            var loops = 0
            while true {
                try Task.checkCancellation()
                loops += 1
                await Task.yield()
            }
        }
        worker.cancel()
        do {
            _ = try await worker.value
            XCTFail("cancelled work should throw")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
    }

    func testTaskGroupCollectsAllResults() async {
        let names = await withTaskGroup(of: String.self, returning: [String].self) { group in
            for item in Catalog.items {
                group.addTask { Slug.make(item.name) }
            }
            var out: [String] = []
            for await name in group { out.append(name) }
            return out.sorted()
        }
        XCTAssertEqual(names, Catalog.items.map { Slug.make($0.name) }.sorted())
    }

    func testThrowingTaskGroupReportsFirstError() async {
        do {
            _ = try await withThrowingTaskGroup(of: Double.self) { group in
                for text in ["1 + 1", "2 * 2", "1 / 0"] {
                    group.addTask { try ExpressionParser.evaluate(text) }
                }
                return try await group.reduce(0, +)
            }
            XCTFail("division by zero should throw")
        } catch {
            XCTAssertEqual(error as? ExpressionError, .divisionByZero)
        }
    }

    func testMainActorWorkRunsOnMainThread() async {
        let onMain = await MainActor.run { Thread.isMainThread }
        XCTAssertTrue(onMain)
    }
}
