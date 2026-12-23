import Foundation

struct CounterState: Equatable {
    var value = 0
    var step = 1
    var minimum = -99
    var maximum = 99
    /// Earlier values, newest last. Capped at `historyLimit`.
    var history: [Int] = []

    static let historyLimit = 20
    static let allowedSteps = [1, 5, 10]

    var canUndo: Bool { !history.isEmpty }
    var canIncrement: Bool { value < maximum }
    var canDecrement: Bool { value > minimum }
}

enum CounterAction: Equatable {
    case increment
    case decrement
    case reset
    case set(Int)
    case setStep(Int)
    case undo
}

/// A pure reducer: same state and action in, same state out.
enum CounterReducer {
    static func reduce(_ state: CounterState, _ action: CounterAction) -> CounterState {
        var next = state
        switch action {
        case .increment:
            next.change(to: state.value + state.step)
        case .decrement:
            next.change(to: state.value - state.step)
        case .reset:
            next.change(to: 0)
        case .set(let value):
            next.change(to: value)
        case .setStep(let step):
            if step > 0 { next.step = step }
        case .undo:
            if let previous = next.history.popLast() { next.value = previous }
        }
        return next
    }

    static func reduce(_ state: CounterState, _ actions: [CounterAction]) -> CounterState {
        actions.reduce(state, reduce)
    }
}

private extension CounterState {
    mutating func change(to newValue: Int) {
        let clamped = Swift.min(Swift.max(newValue, minimum), maximum)
        guard clamped != value else { return }
        history.append(value)
        if history.count > Self.historyLimit { history.removeFirst(history.count - Self.historyLimit) }
        value = clamped
    }
}
