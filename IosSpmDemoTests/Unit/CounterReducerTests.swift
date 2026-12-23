import XCTest
@testable import IosSpmDemo

final class CounterReducerTests: XCTestCase {
    private func run(_ actions: CounterAction..., from state: CounterState = CounterState()) -> CounterState {
        CounterReducer.reduce(state, actions)
    }

    func testStartsAtZero() {
        let state = CounterState()
        XCTAssertEqual(state.value, 0)
        XCTAssertEqual(state.step, 1)
        XCTAssertFalse(state.canUndo)
    }

    func testIncrement() { XCTAssertEqual(run(.increment).value, 1) }
    func testDecrement() { XCTAssertEqual(run(.decrement).value, -1) }
    func testIncrementTwice() { XCTAssertEqual(run(.increment, .increment).value, 2) }
    func testIncrementThenDecrement() { XCTAssertEqual(run(.increment, .decrement).value, 0) }

    func testStepFive() { XCTAssertEqual(run(.setStep(5), .increment).value, 5) }
    func testStepTenDown() { XCTAssertEqual(run(.setStep(10), .decrement, .decrement).value, -20) }

    func testZeroStepIsIgnored() { XCTAssertEqual(run(.setStep(0)).step, 1) }
    func testNegativeStepIsIgnored() { XCTAssertEqual(run(.setStep(-3)).step, 1) }
    func testChangingStepDoesNotTouchHistory() { XCTAssertTrue(run(.setStep(5)).history.isEmpty) }

    func testClampsAtMaximum() {
        let state = run(.set(95), .setStep(10), .increment)
        XCTAssertEqual(state.value, 99)
        XCTAssertFalse(state.canIncrement)
    }

    func testClampsAtMinimum() {
        let state = run(.set(-95), .setStep(10), .decrement)
        XCTAssertEqual(state.value, -99)
        XCTAssertFalse(state.canDecrement)
    }

    func testIncrementAtMaximumAddsNoHistory() {
        let atMax = run(.set(99))
        XCTAssertEqual(run(.increment, from: atMax).history, atMax.history)
    }

    func testSetClampsHigh() { XCTAssertEqual(run(.set(1000)).value, 99) }
    func testSetClampsLow() { XCTAssertEqual(run(.set(-1000)).value, -99) }
    func testSetSameValueAddsNoHistory() { XCTAssertTrue(run(.set(0)).history.isEmpty) }

    func testResetGoesToZero() { XCTAssertEqual(run(.set(42), .reset).value, 0) }
    func testResetAtZeroAddsNoHistory() { XCTAssertTrue(run(.reset).history.isEmpty) }
    func testResetCanBeUndone() { XCTAssertEqual(run(.set(42), .reset, .undo).value, 42) }

    func testUndoRestoresPreviousValue() { XCTAssertEqual(run(.increment, .increment, .undo).value, 1) }
    func testUndoTwice() { XCTAssertEqual(run(.increment, .increment, .undo, .undo).value, 0) }
    func testUndoWithNoHistoryDoesNothing() { XCTAssertEqual(run(.undo), CounterState()) }
    func testUndoEmptiesHistory() { XCTAssertFalse(run(.increment, .undo).canUndo) }

    func testHistoryRecordsEarlierValues() {
        XCTAssertEqual(run(.increment, .increment, .increment).history, [0, 1, 2])
    }

    func testHistoryIsCapped() {
        let actions = [CounterAction](repeating: .increment, count: 30)
        let state = CounterReducer.reduce(CounterState(), actions)
        XCTAssertEqual(state.history.count, CounterState.historyLimit)
        XCTAssertEqual(state.history.first, 10)
        XCTAssertEqual(state.history.last, 29)
    }

    func testCanUndoAfterChange() { XCTAssertTrue(run(.increment).canUndo) }
    func testCanIncrementAtStart() { XCTAssertTrue(CounterState().canIncrement) }
    func testCanDecrementAtStart() { XCTAssertTrue(CounterState().canDecrement) }

    func testCustomBounds() {
        var state = CounterState()
        state.minimum = 0
        state.maximum = 3
        XCTAssertEqual(run(.decrement, from: state).value, 0)
        XCTAssertEqual(run(.increment, .increment, .increment, .increment, from: state).value, 3)
    }

    func testReducerDoesNotMutateInput() {
        let start = CounterState()
        _ = CounterReducer.reduce(start, .increment)
        XCTAssertEqual(start, CounterState())
    }

    func testSameInputSameOutput() {
        let actions: [CounterAction] = [.increment, .setStep(5), .increment, .undo, .decrement, .reset, .undo]
        XCTAssertEqual(CounterReducer.reduce(CounterState(), actions), CounterReducer.reduce(CounterState(), actions))
    }

    func testMixedSequence() {
        let state = run(.increment, .setStep(5), .increment, .decrement, .decrement, .undo)
        XCTAssertEqual(state.value, 1)
        XCTAssertEqual(state.history, [0, 1, 6])
    }

    func testAllowedSteps() {
        XCTAssertEqual(CounterState.allowedSteps, [1, 5, 10])
    }
}
