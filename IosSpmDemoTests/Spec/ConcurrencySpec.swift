import Testing
@testable import IosSpmDemo

@Suite("Concurrency")
struct ConcurrencySpec {
    @Test(arguments: [1, 2, 4, 7, 16, 100])
    func parallelSumMatchesSerial(_ chunks: Int) async {
        let numbers = Array(-500...1500)
        let serial = numbers.reduce(0) { $0 + $1 * $1 }
        #expect(await ParallelWork.sumOfSquares(numbers, chunks: chunks) == serial)
    }

    @Test func parallelSumOfNothing() async {
        #expect(await ParallelWork.sumOfSquares([], chunks: 4) == 0)
    }

    @Test(arguments: [1, 3, 8])
    func parallelPrimeCountMatchesSieve(_ chunks: Int) async {
        #expect(await ParallelWork.primeCount(upTo: 50_000, chunks: chunks) == ParallelWork.primes(upTo: 50_000).count)
    }

    @Test func concurrentMapKeepsOrder() async {
        let input = Array(0..<200)
        let output = await ParallelWork.map(input) { value -> Int in
            // Later items yield less, so they tend to finish first.
            for _ in 0..<(200 - value) % 7 { await Task.yield() }
            return value * 3
        }
        #expect(output == input.map { $0 * 3 })
    }

    @Test func actorCountsEveryIncrement() async {
        let tally = TallyCounter()
        await withTaskGroup(of: Void.self) { group in
            for i in 1...500 {
                group.addTask { await tally.add(i) }
            }
        }
        #expect(await tally.value == 125_250)
        #expect(await tally.increments == 500)
    }

    @Test func stateStreamYieldsEveryState() async {
        let actions: [CounterAction] = [.increment, .increment, .setStep(5), .increment, .undo, .reset]
        var values: [Int] = []
        for await state in CounterStateStream.states(from: actions) {
            values.append(state.value)
        }
        #expect(values == [1, 2, 2, 7, 2, 0])
    }

    @Test func asyncLetRunsSideBySide() async {
        async let low = ParallelWork.sumOfSquares(Array(1...1000), chunks: 4)
        async let high = ParallelWork.sumOfSquares(Array(1001...2000), chunks: 4)
        let (a, b) = await (low, high)
        #expect(await a + b == ParallelWork.sumOfSquares(Array(1...2000), chunks: 1))
    }
}
