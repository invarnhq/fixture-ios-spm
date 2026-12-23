import SwiftUI

struct CounterScreen: View {
    @State private var state = CounterState()

    private func send(_ action: CounterAction) {
        state = CounterReducer.reduce(state, action)
    }

    var body: some View {
        VStack(spacing: 24) {
            CounterBadge(value: state.value)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(state.value)")
                .accessibilityIdentifier("counter.value")

            Picker("Step", selection: Binding(get: { state.step }, set: { send(.setStep($0)) })) {
                ForEach(CounterState.allowedSteps, id: \.self) { step in
                    Text("Step \(step)").tag(step)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("counter.step")

            HStack(spacing: 16) {
                Button {
                    send(.decrement)
                } label: {
                    Image(systemName: "minus").frame(width: 44, height: 32)
                }
                .disabled(!state.canDecrement)
                .accessibilityLabel("Decrement")
                .accessibilityIdentifier("counter.decrement")

                Button {
                    send(.increment)
                } label: {
                    Image(systemName: "plus").frame(width: 44, height: 32)
                }
                .disabled(!state.canIncrement)
                .accessibilityLabel("Increment")
                .accessibilityIdentifier("counter.increment")
            }
            .buttonStyle(.bordered)

            HStack(spacing: 16) {
                Button("Undo") { send(.undo) }
                    .disabled(!state.canUndo)
                    .accessibilityIdentifier("counter.undo")
                Button("Reset") { send(.reset) }
                    .accessibilityIdentifier("counter.reset")
            }

            Text("Range \(state.minimum) to \(state.maximum)")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(24)
        .navigationTitle("Counter")
    }
}
