import Foundation

/// Small helpers that spread work over a task group. Results never depend on
/// which child task finishes first.
enum ParallelWork {
    static func sumOfSquares(_ numbers: [Int], chunks: Int) async -> Int {
        let size = max(1, (numbers.count + max(chunks, 1) - 1) / max(chunks, 1))
        return await withTaskGroup(of: Int.self) { group in
            var start = 0
            while start < numbers.count {
                let slice = Array(numbers[start..<min(start + size, numbers.count)])
                group.addTask { slice.reduce(0) { $0 + $1 * $1 } }
                start += size
            }
            var total = 0
            for await part in group { total += part }
            return total
        }
    }

    /// Like `map`, but runs `transform` concurrently. Output order matches input.
    static func map<T: Sendable, U: Sendable>(
        _ items: [T],
        transform: @escaping @Sendable (T) async -> U
    ) async -> [U] {
        await withTaskGroup(of: (Int, U).self) { group in
            for (index, item) in items.enumerated() {
                group.addTask { (index, await transform(item)) }
            }
            var results = [U?](repeating: nil, count: items.count)
            for await (index, value) in group { results[index] = value }
            return results.map { $0! }
        }
    }

    static func primes(upTo limit: Int) -> [Int] {
        guard limit >= 2 else { return [] }
        var sieve = [Bool](repeating: true, count: limit + 1)
        sieve[0] = false
        sieve[1] = false
        var p = 2
        while p * p <= limit {
            if sieve[p] {
                var multiple = p * p
                while multiple <= limit {
                    sieve[multiple] = false
                    multiple += p
                }
            }
            p += 1
        }
        return sieve.indices.filter { sieve[$0] }
    }

    /// Counts primes in `0...limit` by splitting the range over a task group.
    static func primeCount(upTo limit: Int, chunks: Int) async -> Int {
        let primes = primes(upTo: Int(Double(limit).squareRoot()) + 1)
        let size = max(1, (limit + 1) / max(chunks, 1) + 1)
        return await withTaskGroup(of: Int.self) { group in
            var low = 0
            while low <= limit {
                let lo = low
                let hi = min(low + size - 1, limit)
                group.addTask { Self.countPrimes(in: lo...hi, using: primes) }
                low += size
            }
            var total = 0
            for await count in group { total += count }
            return total
        }
    }

    private static func countPrimes(in range: ClosedRange<Int>, using primes: [Int]) -> Int {
        var count = 0
        for n in range where n >= 2 {
            var isPrime = true
            for p in primes {
                if p * p > n { break }
                if n % p == 0 { isPrime = false; break }
            }
            if isPrime { count += 1 }
        }
        return count
    }
}

/// A counter that many tasks can bump at once.
actor TallyCounter {
    private(set) var value = 0
    private(set) var increments = 0

    func add(_ amount: Int) {
        value += amount
        increments += 1
    }
}

/// Feeds counter actions through the reducer and publishes every state.
enum CounterStateStream {
    static func states(from actions: [CounterAction], initial: CounterState = CounterState()) -> AsyncStream<CounterState> {
        AsyncStream { continuation in
            var state = initial
            for action in actions {
                state = CounterReducer.reduce(state, action)
                continuation.yield(state)
            }
            continuation.finish()
        }
    }
}
